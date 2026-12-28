import 'package:api_contract/api_contract.dart';

/// O que a Juju diz ao mudar um ajuste ou abrir uma tela. Quem escreve é o
/// servidor: não há nada para a IA acrescentar.
abstract final class AppWords {
  static const _orbs = {
    'vidro': 'a esfera de vidro',
    'nevoa': 'a névoa de luz',
    'fios': 'os fios de luz',
    'polen': 'o globo de pólen',
    'sempre_viva': 'a sempre-viva',
  };

  static const _modes = {
    'padrao': 'Voltei ao modo Padrão: Pro na escrita e Flash na voz.',
    'flash': 'Pronto, agora respondo no modo Flash, mais rápido.',
    'pro':
        'Pronto, agora respondo no modo Pro: penso melhor e demoro um pouco '
        'mais.',
    'inteligente':
        'Pronto, agora escolho a cada pergunta: Flash no que é simples e Pro '
        'no que pede análise.',
  };

  /// A frase de quem mudou [setting] para [value].
  static String changed(AppSetting setting, String value) {
    final isOn = value == AppSetting.on;
    return switch (setting) {
      AppSetting.theme => 'Pronto, o app está no tema $value.',
      AppSetting.orb => 'Pronto, o orbe agora é ${_orbs[value]}.',
      AppSetting.mode => _modes[value]!,
      AppSetting.sounds => isOn ? 'Liguei os sons.' : 'Desliguei os sons.',
      AppSetting.haptics =>
        isOn ? 'Liguei a vibração.' : 'Desliguei a vibração.',
      AppSetting.reminders =>
        isOn
            ? 'Liguei os lembretes de conta a vencer.'
            : 'Desliguei os lembretes de conta a vencer.',
      AppSetting.readsAloud =>
        isOn
            ? 'Agora leio em voz alta todas as respostas.'
            : 'Agora só falo quando você falar comigo.',
      AppSetting.bargeIn =>
        isOn
            ? 'Pode me interromper falando por cima.'
            : 'Agora só paro com um toque.',
    };
  }

  /// O nome da tela, com o artigo; [item] é o cartão ou a dívida.
  static String nameOf(AppScreen screen, String? item) => switch (screen) {
    AppScreen.month => 'o Meu mês',
    AppScreen.history => 'os meses fechados',
    AppScreen.money => 'o Meu dinheiro',
    AppScreen.bills => 'as Minhas contas',
    AppScreen.voucher => 'o vale alimentação',
    AppScreen.entries => 'os lançamentos',
    AppScreen.cards => 'os cartões',
    AppScreen.statement => 'a fatura de $item',
    AppScreen.debts => 'as dívidas',
    AppScreen.debt => 'a dívida $item',
    AppScreen.goals => 'as metas',
    AppScreen.notes => 'as anotações',
    AppScreen.report => 'o relatório',
    AppScreen.settings => 'os Ajustes',
    AppScreen.noticeHealth => 'a leitura das notificações',
    AppScreen.accessKey => 'a chave de acesso',
    AppScreen.jujuVoice => 'a minha voz',
    AppScreen.help => 'a ajuda',
  };
}
