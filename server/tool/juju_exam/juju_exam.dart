import 'dart:convert';
import 'dart:io';

import 'package:api_contract/api_contract.dart';
import 'package:path/path.dart' as p;
import 'package:persistence/persistence.dart';
import 'package:server/src/ai/ai_models.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/deepseek_chat_client.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/app.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/auth/household_key.dart';
import 'package:server/src/auth/session_book.dart';
import 'package:shelf/shelf.dart';

import 'app_cases.dart';
import 'exam_case.dart';
import 'exam_cases.dart';
import 'exam_clock.dart';
import 'exam_grade.dart';
import 'exam_house.dart';
import 'exam_undo.dart';
import 'mode_cases.dart';
import 'registry_cases.dart';
import 'spy_chat_client.dart';
import 'undo_cases.dart';

const _key = 'chave-ficticia-da-prova-da-juju';
const _parallel = 6;

/// Pergunta como o app de hoje, que desenha fichas e cartões (RN-1200).
Map<String, String> get _headers => {
  'authorization': 'Bearer $_key',
  AnswerPiece.header: '1',
  JujuMode.header: _mode.wire,
};

JujuMode _mode = JujuMode.pro;

const List<ExamCase> _all = [
  ...examCases,
  ...registryCases,
  ...undoCases,
  ...appCases,
  ...modeCases,
];

/// A prova da Juju: faz as perguntas de `exam_cases.dart` à IA de verdade,
/// sobre uma casa inventada numa pasta temporária, e corrige.
///
/// ```text
/// juju_exam [--voz] [--respostas] [--modo=inteligente] [grupo]
/// ```
///
/// Com `--respostas`, mostra também as respostas certas.
/// Roda onde está a credencial da DeepSeek. Nunca abre os dados da casa.
Future<void> main(List<String> arguments) async {
  final folder = Platform.environment['CREDENTIALS_DIRECTORY'] ?? '.';
  final key = File(p.join(folder, DeepSeekChatClient.credentialName));
  final spoken = arguments.contains('--voz');
  _mode = _modeIn(arguments, spoken: spoken);
  final group = arguments.where((each) => !each.startsWith('--')).firstOrNull;
  final cases = _casesOf(group);
  final client = DeepSeekChatClient(
    apiKey: key.readAsStringSync().trim(),
    models: AiModels.fromEnvironment(Platform.environment),
  );
  final runs = <ExamRun>[];
  var (sent, received) = (0, 0);
  for (var i = 0; i < cases.length; i += _parallel) {
    final batch = cases.skip(i).take(_parallel);
    await Future.wait([
      for (final each in batch)
        () async {
          final spy = SpyChatClient(client);
          runs.add(await _run(each, spy, spoken: spoken));
          sent += spy.prompt;
          received += spy.completion;
        }(),
    ]);
  }
  _report(runs, showAll: arguments.contains('--respostas'));
  stdout.writeln('tokens: $sent enviados, $received recebidos');
}

/// Sem `--modo`, o de fábrica do app: Flash na voz, Pro na escrita.
JujuMode _modeIn(List<String> arguments, {required bool spoken}) {
  final asked = arguments.where((each) => each.startsWith('--modo='));
  return JujuMode.parse(asked.firstOrNull?.split('=').last) ??
      (spoken ? JujuMode.flash : JujuMode.pro);
}

List<ExamCase> _casesOf(String? group) => [
  for (final each in _all)
    if (group == null || each.group == group) each,
];

Future<ExamRun> _run(
  ExamCase asked,
  SpyChatClient spy, {
  required bool spoken,
}) async {
  final data = Directory.systemTemp.createTempSync('juju-prova-');
  try {
    final store = await FileEventStore.open(
      data,
      AesGcmRecordCipher(List.generate(32, (i) => i)),
    );
    final app = _app(store, spy);
    await _furnish(app);
    final before = _types(store);
    final (body, took) = await _talk(app, asked.turns, spoken: spoken);
    return _noted(asked, spy, body, _since(before, _types(store)), took);
  } finally {
    data.deleteSync(recursive: true);
  }
}

ExamRun _noted(
  ExamCase asked,
  SpyChatClient spy,
  Map<String, Object?> body,
  Map<String, int> written,
  Duration took,
) => (
  asked: asked,
  answer: '${body['text'] ?? ''}',
  tools: spy.tools,
  written: written,
  pieces: _pieces(body),
  missing: _missing(body),
  models: spy.models,
  isSmart: _mode == JujuMode.smart,
  isFallback: body['fallback'] == true,
  took: took,
);

/// Monta a casa inventada.
Future<void> _furnish(App app) async {
  for (final (path, body) in ExamHouse.requests) {
    await _post(app, path, body);
  }
}

/// Faz as perguntas em sequência e devolve a última resposta e quanto ela
/// demorou: na voz, até a primeira frase; na escrita, inteira.
Future<(Map<String, Object?>, Duration)> _talk(
  App app,
  List<String> turns, {
  required bool spoken,
}) async {
  var body = <String, Object?>{};
  Duration? heard;
  final elapsed = Stopwatch()..start();
  for (final said in turns) {
    if (said == ExamCase.undo) {
      await _undo(app, body);
      continue;
    }
    elapsed.reset();
    if (spoken) {
      Duration? first;
      body = await _hear(app, said, onPiece: () => first ??= elapsed.elapsed);
      heard = first;
    } else {
      body = await _post(app, '/v1/assistant/ask', {'message': said});
    }
  }
  return (body, heard ?? elapsed.elapsed);
}

/// Desfaz o que a resposta [body] gravou, pelas rotas que o app usa.
Future<void> _undo(App app, Map<String, Object?> body) async {
  for (final (method, path, fact) in ExamUndo.of(body)) {
    await _post(app, path, fact, method: method);
  }
}

/// Pergunta como a conversa por voz, aos pedaços; [onPiece] a cada frase.
Future<Map<String, Object?>> _hear(
  App app,
  String said, {
  required void Function() onPiece,
}) async {
  final response = await app.handler(
    Request(
      'POST',
      Uri.parse('http://localhost/v1/assistant/ask'),
      headers: _headers,
      body: jsonEncode({'message': said, 'voice': true, 'stream': true}),
    ),
  );
  var last = <String, Object?>{};
  final lines = response.read().transform(utf8.decoder);
  await for (final line in lines.transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    last = (jsonDecode(line) as Map).cast();
    if (last.containsKey('piece')) onPiece();
  }
  return (last['answer'] as Map?)?.cast() ?? last;
}

App _app(FileEventStore store, SpyChatClient spy) => App(
  store: store,
  clock: const ExamClock(),
  log: (_) {},
  sessions: SessionBook(),
  householdKey: HouseholdKey(_key),
  assistant: AssistantService(
    client: spy,
    budget: TokenBudget(store, monthlyLimit: 10000000),
    breaker: CircuitBreaker(),
  ),
);

Future<Map<String, Object?>> _post(
  App app,
  String path,
  Map<String, Object?> body, {
  String method = 'POST',
}) async {
  final response = await app.handler(
    Request(
      method,
      Uri.parse('http://localhost$path'),
      headers: _headers,
      body: jsonEncode(body),
    ),
  );
  final text = await response.readAsString();
  if (response.statusCode >= 400) {
    stdout.writeln('$path: ${response.statusCode} $text');
  }
  return (jsonDecode(text) as Map).cast();
}

/// Os tipos do que o app desenharia.
List<String> _pieces(Map<String, Object?> body) => [
  for (final piece in body['pecas'] as List? ?? const [])
    if (piece is Map) '${piece['tipo']}',
];

/// Quantos dados as fichas deixaram em aberto.
int _missing(Map<String, Object?> body) => [
  for (final form in body['propostas'] as List? ?? const [])
    if (form is Map) ...?(form['faltando'] as List?),
].length;

/// Os fatos do livro por tipo; o uso de tokens não é do livro.
Map<String, int> _types(FileEventStore store) {
  final count = <String, int>{};
  for (final event in store.events) {
    if (event.type.startsWith('ai.')) continue;
    count[event.type] = (count[event.type] ?? 0) + 1;
  }
  return count;
}

Map<String, int> _since(Map<String, int> before, Map<String, int> after) => {
  for (final MapEntry(:key, :value) in after.entries)
    if (value > (before[key] ?? 0)) key: value - (before[key] ?? 0),
};

void _report(List<ExamRun> runs, {required bool showAll}) {
  final byGroup = <String, (int, int)>{};
  for (final run in runs) {
    final errors = ExamGrade.of(run);
    final (right, all) = byGroup[run.asked.group] ?? (0, 0);
    byGroup[run.asked.group] = (right + (errors.isEmpty ? 1 : 0), all + 1);
    if (errors.isNotEmpty || showAll) _show(run, errors);
  }
  var (right, all) = (0, 0);
  for (final MapEntry(:key, value: (good, total)) in byGroup.entries) {
    stdout.writeln('$key: $good de $total');
    right += good;
    all += total;
  }
  final times = [for (final run in runs) run.took.inMilliseconds]..sort();
  stdout
    ..writeln('TOTAL: $right de $all')
    ..writeln(
      'tempo: metade em até ${times[times.length ~/ 2]} ms, '
      '90% em até ${times[times.length * 9 ~/ 10]} ms',
    );
}

void _show(ExamRun run, List<String> errors) {
  final models = run.models.join(' > ');
  if (errors.isEmpty) {
    stdout.writeln('certa ($models): "${run.answer}"');
    return;
  }
  stdout
    ..writeln('ERRO [${run.asked.group}] ${run.asked.turns.join(' / ')}')
    ..writeln('  ${errors.join('; ')}')
    ..writeln('  ferramentas: ${run.tools.join(', ')}')
    ..writeln('  modelos: $models')
    ..writeln('  "${run.answer}"');
}
