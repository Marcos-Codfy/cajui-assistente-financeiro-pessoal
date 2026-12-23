import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:persistence/persistence.dart';
import 'package:server/src/ai/ai_models.dart';
import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/claude_chat_client.dart';
import 'package:server/src/ai/deepseek_chat_client.dart';
import 'package:server/src/ai_pieces.dart';
import 'package:server/src/app.dart';
import 'package:server/src/assistant/conversation_window.dart';
import 'package:server/src/assistant/memory/talk_store.dart';
import 'package:server/src/auth/household_key.dart';
import 'package:server/src/auth/session_book.dart';
import 'package:server/src/auth/totp.dart';
import 'package:server/src/system_clock.dart';
import 'package:shelf/shelf_io.dart' as io;

/// O servidor do Cajui.
///
/// ```text
/// server serve  <pasta-de-dados> [--key-file <arquivo>] [--access-key-file <arquivo>]
/// server db     verify|cat|export <pasta-de-dados> [--key-file <arquivo>]
/// ```
///
/// `serve` sobe a API. `db` é o `dbtool` da ADR-005: a resposta ao "ler por
/// SSH" num registro cifrado, **só de leitura**. O `enroll`, que emitia o
/// código de cadastro de aparelho, saiu com a ADR-024: quem entra é quem
/// tem a chave da casa.
Future<void> main(List<String> arguments) async {
  if (arguments.length < 2) {
    stderr.writeln('uso: server serve|db <pasta-de-dados> [--key-file f]');
    exitCode = 64;
    return;
  }
  final data = Directory(arguments[1]);
  switch (arguments.first) {
    case 'serve':
      await _serve(
        data,
        _keyFile(arguments),
        accessKeyFile: _flag(arguments, '--access-key-file'),
      );
    case 'db':
      // O `dbtool` da ADR-005 existia no pacote e **nunca tinha sido ligado
      // a um executável**: a ferramenta que a ADR promete para ler o
      // registro cifrado não era alcançável por ninguém.
      exitCode = await DbTool(stdout).run(arguments.skip(1).toList());
    default:
      exitCode = 64;
  }
}

/// A chave vem da credencial do systemd; `--key-file` existe para rodar fora
/// de um serviço, em desenvolvimento.
String _keyFile(List<String> arguments) {
  final path =
      _flag(arguments, '--key-file') ??
      DataKey.systemdCredentialPath(Platform.environment);
  if (path == null) {
    throw StateError('Sem chave de dados: use --key-file ou uma credencial.');
  }
  return path;
}

/// O valor que segue a opção [name], ou `null` quando ela não veio.
String? _flag(List<String> arguments, String name) {
  final at = arguments.indexOf(name);
  return at >= 0 && at + 1 < arguments.length ? arguments[at + 1] : null;
}

/// Com a credencial da DeepSeek, a IA entra por cima das regras locais e o
/// assistente responde; sem ela, o servidor sobe só com as regras, o
/// assistente diz que está fora do ar, e tudo o mais continua funcionando.
AiPieces _ai(EventStore store, ConversationWindow window) {
  final client = _client(Platform.environment['CREDENTIALS_DIRECTORY']);
  if (client != null) {
    return AiPieces.over(client, store, warn: stdout.writeln, window: window);
  }
  stdout.writeln('sem credencial da IA: classificando só pelas regras locais');
  return const AiPieces.none();
}

/// Quem fala com a IA. Com a credencial do Claude instalada, ele (o dono
/// usou por um dia em 18/10/2026); senão a DeepSeek, como sempre. Voltar à
/// DeepSeek é tirar a credencial do Claude — o resto não muda.
ChatClient? _client(String? directory) {
  if (directory == null) return null;
  String? key(String name) {
    final file = File(p.join(directory, name));
    return file.existsSync() ? file.readAsStringSync().trim() : null;
  }

  if (key(ClaudeChatClient.credentialName) case final claude?) {
    stdout.writeln('IA: Claude (${ClaudeChatClient.model})');
    return ClaudeChatClient(apiKey: claude);
  }
  if (key(DeepSeekChatClient.credentialName) case final deepSeek?) {
    final models = AiModels.fromEnvironment(Platform.environment);
    stdout.writeln(
      'IA: DeepSeek (conversa ${models.chat}, voz ${models.spoken}, '
      'imagem ${models.image}, texto ${models.extract})',
    );
    return DeepSeekChatClient(apiKey: deepSeek, models: models);
  }
  return null;
}

/// O servidor montado sobre o registro [store]: a IA se houver credencial,
/// a chave da casa (ADR-020) e a origem da web. Sem a chave o servidor
/// sobe, responde se está de pé e não deixa ninguém entrar — e diz isso
/// no registro do serviço, que é onde quem fez o deploy vai olhar.
App _app(EventStore store, ConversationWindow window, {String? accessKeyFile}) {
  final ai = _ai(store, window);
  final key = HouseholdKey.load(
    environment: Platform.environment,
    file: accessKeyFile,
  );
  if (key == null) stdout.writeln('sem chave da casa: ninguém vai entrar');
  final totp = Totp.load(environment: Platform.environment);
  if (totp == null) {
    stdout.writeln('sem segredo do autenticador: a web entra só com a chave');
  }
  return App(
    store: store,
    clock: const SystemClock(),
    log: stdout.writeln,
    sessions: SessionBook(),
    classifier: ai.classifier,
    assistant: ai.assistant,
    statementReader: ai.statements,
    householdKey: key,
    totp: totp,
    // Um ensaio em outra Vercel troca a origem sem recompilar.
    webOrigin: Platform.environment['WEB_ORIGIN'] ?? App.defaultWebOrigin,
    voices: _voices(Platform.environment['VOICES_DIR']),
  );
}

/// A pasta das vozes extras (BL-144), se o deploy a configurou e ela existe.
Directory? _voices(String? path) {
  if (path == null) return null;
  final dir = Directory(path);
  return dir.existsSync() ? dir : null;
}

Future<void> _serve(
  Directory data,
  String keyFile, {
  String? accessKeyFile,
}) async {
  final cipher = AesGcmRecordCipher(DataKey.read(keyFile));
  final store = await FileEventStore.open(data, cipher);
  // A conversa fica ao lado do registro, cifrada com a mesma chave (RN-1176).
  final talks = TalkStore(
    FileSnapshotStore(data, cipher),
    warn: stdout.writeln,
  );
  final window = await ConversationWindow.restored(talks);
  final app = _app(store, window, accessKeyFile: accessKeyFile);
  // Só na própria máquina: quem recebe a internet é o Caddy (ADR-003 · T-36).
  final host = Platform.environment['HOST'] ?? '127.0.0.1';
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final server = await io.serve(app.handler, InternetAddress(host), port);
  stdout.writeln('ouvindo em http://${server.address.host}:${server.port}');
}
