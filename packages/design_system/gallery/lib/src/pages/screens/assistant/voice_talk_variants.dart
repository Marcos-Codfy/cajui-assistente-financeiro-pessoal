import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/samples/live_card_form.dart';
import 'package:gallery/src/pages/screens/assistant/juju_mode_replica.dart';
import 'package:gallery/src/pages/screens/assistant/juju_voice_rows_replica.dart';
import 'package:gallery/src/pages/screens/assistant/voice_orb_look_replica.dart';
import 'package:gallery/src/pages/screens/assistant/voice_talk_replica.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// A conversa por voz e o visual do orbe, na vitrine da Juju (07/12/2026).
///
/// A gallery acompanha cada mudança do app: a tela de voz em cada vez da
/// conversa, e a escolha do desenho do orbe que fica em Ajustes.
abstract final class VoiceTalkVariants {
  static const _question = 'Quanto eu tenho agora?';

  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [
    _listening(),
    _thinking(),
    _speaking(),
    _card(),
    _unheard(),
    _look(),
    _persona(),
    _mode(),
  ];

  static ScreenVariant _listening() => _talk(
    'Voz · ouvindo',
    'Abre ouvindo, sem a janela do Google: o orbe pulsa com a voz de quem '
        'fala, e o texto aparece enquanto a pessoa ainda fala.',
    const VoiceTalkReplica(
      mood: CajuiVoiceMood.listening,
      status: 'Ouvindo',
      hint: 'Pode falar',
      spoken: 'Quanto eu tenho',
    ),
  );

  static ScreenVariant _thinking() => _talk(
    'Voz · pensando',
    'A pergunta foi ouvida: uma vibração curta avisa, sem som, para não '
        'entrar no microfone. Os fios mudam de ritmo enquanto ela pensa. Se a primeira frase demora, ela diz "Deixa eu '
        'ver.". Tocar no orbe cancela a pergunta e volta a ouvir.',
    const VoiceTalkReplica(
      mood: CajuiVoiceMood.thinking,
      status: 'Pensando',
      hint: 'Toque no orbe para interromper',
      spoken: _question,
    ),
  );

  static ScreenVariant _speaking() => _talk(
    'Voz · falando',
    'A cada vez que passa de um para o outro, o celular vibra, e só. Ela começa a falar na primeira frase, enquanto o resto ainda chega. A '
        'legenda mostra a frase que está tocando, e o orbe pulsa com a voz '
        'dela. Tocar no orbe, ou falar por cima, interrompe.',
    const VoiceTalkReplica(
      mood: CajuiVoiceMood.speaking,
      status: 'Falando',
      hint: 'Toque no orbe para interromper',
      spoken: _question,
      answer: 'Você tem dois mil e setenta e sete reais.',
    ),
  );

  static ScreenVariant _card() => _talk(
    'Voz · com cartão',
    'Quando a resposta traz um cadastro, o orbe sobe e encolhe, e a ficha '
        'aparece embaixo. Dá para responder falando ou tocando.',
    const VoiceTalkReplica(
      mood: CajuiVoiceMood.speaking,
      status: 'Falando',
      hint: 'Toque no orbe para interromper',
      answer: 'Em que dia a fatura vence?',
      card: LiveCardForm(name: 'Jabuti', closingDay: 5),
    ),
  );

  static ScreenVariant _unheard() => _talk(
    'Voz · não ouviu',
    'Abriu e nenhuma palavra foi entendida: a conversa pausa e diz o que '
        'conferir, em vez de fechar sem explicação. Dali mesmo dá para baixar '
        'o reconhecedor de fala do Cajui, que não depende do celular.',
    const VoiceTalkReplica(
      mood: CajuiVoiceMood.idle,
      status: 'Pausada',
      hint: 'Toque no orbe para continuar',
      answer:
          'Não ouvi nada até agora. Confira se o microfone está liberado e '
          'toque em continuar, ou saia e escreva a sua pergunta.',
      offer: 'Baixar o reconhecedor de fala (671 MB)',
    ),
  );

  static ScreenVariant _look() => ScreenVariant(
    label: 'Visual do orbe',
    note:
        'Em Ajustes, na voz da Juju: cinco desenhos com a mesma paleta. '
        'Tocar já troca, e a prévia mostra na hora. As Fitas de luz são o '
        'padrão.',
    builder: (_) => const VoiceOrbLookReplica(),
  );

  static ScreenVariant _persona() => ScreenVariant(
    label: 'Voz da Juju',
    note:
        'Em Ajustes: de quem é a voz. A Cla é a padrão, treinada com a '
        'gravação dela, que autorizou o uso, e desce só do servidor da casa, '
        'com a chave de acesso; a Dora fica como segunda opção. Embaixo, como '
        'ela ouve: o reconhecedor de fala do Cajui, igual em todo celular.',
    builder: (_) => const JujuVoiceRowsReplica(),
  );

  static ScreenVariant _mode() => ScreenVariant(
    label: 'Escolher o modelo',
    note:
        'RN-1209: a pílula aparece embaixo do campo quando a pessoa toca para '
        'escrever, e abre a escolha. O chat vem no Pro e a conversa por voz, '
        'que tem a mesma pílula no alto, no Flash. No Inteligente, uma linha '
        'discreta embaixo da resposta diz qual dos dois respondeu.',
    builder: (_) => const JujuModeReplica(),
  );

  static ScreenVariant _talk(String label, String note, Widget screen) =>
      ScreenVariant(label: label, note: note, builder: (_) => screen);
}
