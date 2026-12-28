import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_tool.dart';

/// As ferramentas que mexem no app, e não no livro: mostrar as contas, montar
/// o relatório, mudar um ajuste e abrir uma tela.
///
/// Só vão para o modelo quando o app disse que sabe desenhar as peças
/// (RN-1200).
abstract final class AppToolCatalog {
  /// As contas em aberto, com o "Paguei".
  static const showBills = 'mostrar_contas';

  /// O relatório montado na conversa.
  static const buildReport = 'montar_relatorio';

  /// Muda um ajuste do app.
  static const changeSetting = 'mudar_ajuste';

  /// Leva a pessoa a uma tela.
  static const openScreen = 'abrir_tela';

  /// As ferramentas, como vão para o modelo. Só com [modes] ele fica sabendo
  /// da escolha do modelo: o app de antes diria que trocou sem trocar.
  static List<ChatTool> toolsWith({required bool modes}) =>
      modes ? tools : _withoutModes;

  /// Todas as ferramentas do app.
  static final List<ChatTool> tools = [..._fixed, _settings(AppSetting.values)];

  static final List<ChatTool> _withoutModes = [
    ..._fixed,
    _settings([
      for (final setting in AppSetting.values)
        if (!setting.isModel) setting,
    ]),
  ];

  static final List<ChatTool> _fixed = [
    const ChatTool(
      name: showBills,
      description:
          'Mostra na conversa a lista das contas em aberto, com um botão de '
          'pagar em cada uma: "o que falta pagar?", "me mostra as contas".',
      parameters: {'type': 'object', 'properties': <String, Object?>{}},
    ),
    const ChatTool(
      name: buildReport,
      description:
          'Monta na conversa o relatório de um mês, com gráficos e botões de '
          'PDF e planilha: "me faz um relatório", "quero o fechamento de '
          'novembro". O app desenha os números; você escreve só a leitura.',
      parameters: {
        'type': 'object',
        'properties': {
          'mes': {
            'type': 'string',
            'description': 'AAAA-MM. Omita para o mês de hoje.',
          },
        },
      },
    ),
    ChatTool(
      name: openScreen,
      description:
          'Abre uma tela do app: "me mostra a fatura do Neon", "abre as '
          'metas". Só quando ela pedir para ver ou mexer. Pergunta, como '
          '"o cartão está cadastrado?", se responde em palavras. fatura pede o id do cartão, e divida, o da dívida.',
      parameters: {
        'type': 'object',
        'properties': {
          'tela': {
            'type': 'string',
            'enum': [for (final screen in AppScreen.values) screen.wire],
          },
          'id': const {'type': 'string'},
        },
        'required': const ['tela'],
      },
    ),
  ];

  /// A ferramenta que muda um dos ajustes de [offered].
  static ChatTool _settings(List<AppSetting> offered) => ChatTool(
    name: changeSetting,
    description:
        'Muda um ajuste do app na hora: "deixa escuro", "tira o som". '
        'Valores de tema: ${_options(AppSetting.theme)}; de orbe: '
        '${_options(AppSetting.orb)}; dos outros: '
        '${_options(AppSetting.sounds)}. ler_respostas é ler em voz alta o '
        'que foi digitado; lembretes são os de conta a vencer.'
        '${offered.contains(AppSetting.chatMode) ? _aboutModes : ''}',
    parameters: {
      'type': 'object',
      'properties': {
        'ajuste': {
          'type': 'string',
          'enum': [for (final setting in offered) setting.wire],
        },
        'valor': const {'type': 'string'},
      },
      'required': const ['ajuste', 'valor'],
    },
  );

  static final _aboutModes =
      ' modelo_do_chat é como você pensa na conversa escrita, e '
      'modelo_da_voz, na conversa por voz, com os valores '
      '${_options(AppSetting.chatMode)}: flash responde mais rápido, pro '
      'pensa melhor e inteligente escolhe a cada pergunta. Se ela não disser '
      'em qual das duas, mude só a que vocês estão usando agora. Mude só '
      'quando ela pedir a troca.';

  static String _options(AppSetting setting) => setting.options.join(' ou ');
}
