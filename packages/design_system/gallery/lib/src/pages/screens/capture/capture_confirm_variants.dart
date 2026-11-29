import 'package:design_system/design_system.dart';
import 'package:gallery/src/pages/screens/capture/capture_confirm_screen.dart';
import 'package:gallery/src/pages/screens/capture/capture_sample.dart';
import 'package:gallery/src/pages/screens/capture/capture_warnings.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// Os estados da conferência de um comprovante: o mesmo formulário, cada
/// um com um jeito de a leitura ter chegado.
abstract final class CaptureConfirmVariants {
  /// O nome do estado em que a página abre: a tela mais completa do fluxo.
  static const confirming = 'Confirmando';

  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [
    for (final (label, note, sample) in [..._plain, ..._warned])
      ScreenVariant(
        label: label,
        note: note,
        builder: (_) => CaptureConfirmScreen(sample),
      ),
  ];

  /// Os estados sem aviso: o nome, a nota e o comprovante lido.
  static const List<(String, String, CaptureSample)> _plain = [
    (
      confirming,
      'O formulário de lançar já preenchido. A confiança vai em rótulo e '
          'ícone, e os chips são as outras categorias que o lugar sugere.',
      CaptureSample(
        cents: 18640,
        description: 'Mercado Boa Compra',
        confidence: CajuiConfidenceLevel.high,
        category: 'Mercado',
        method: 'Vale alimentação',
        alternatives: ['Padaria', 'Higiene e beleza'],
      ),
    ),
    (
      'Em dúvida',
      'RN-753: mais de um número sem rótulo vira chips, do maior para o '
          'menor. A categoria vem com a candidata mais provável no campo.',
      CaptureSample(
        cents: 9870,
        description: 'Drogaria Central',
        confidence: CajuiConfidenceLevel.medium,
        category: 'Remédio',
        amountCandidates: [9870, 9150],
        alternatives: ['Higiene e beleza', 'Mercado'],
      ),
    ),
    (
      'Sem valor',
      'A leitura não achou o valor: o botão diz o que falta, em vez de '
          'ficar apagado e mudo.',
      CaptureSample(
        cents: 0,
        description: 'Lanchonete do Ipê',
        confidence: CajuiConfidenceLevel.low,
      ),
    ),
  ];

  /// Os estados com aviso acima dos campos.
  static final List<(String, String, CaptureSample)> _warned = [
    (
      'Parece repetido',
      'RN-221: mesmo valor, dia e lugar de um lançamento que já existe. É '
          'aviso, não bloqueio: dois cafés iguais no mesmo dia existem.',
      CaptureSample(
        cents: 850,
        description: 'Padaria Central',
        confidence: CajuiConfidenceLevel.high,
        category: 'Padaria',
        method: 'Pix',
        warnings: [CaptureWarnings.duplicate(850, 'Padaria Central')],
      ),
    ),
    (
      'Já lançado pela notificação',
      'RN-1076: a notificação do banco já lançou este Pix. "É o mesmo" '
          'descarta sem gravar nada.',
      CaptureSample(
        cents: 15000,
        description: 'Rita M Souza',
        confidence: CajuiConfidenceLevel.low,
        method: 'Pix',
        warnings: [CaptureWarnings.twin(15000, 'Rita M Souza', 'Outros')],
      ),
    ),
    (
      'Entre contas da casa',
      'RN-1074: o Pix foi para alguém da casa. "Não lançar" descarta; '
          'lançar continua possível.',
      CaptureSample(
        cents: 50000,
        description: 'Ana Ribeiro',
        confidence: CajuiConfidenceLevel.low,
        method: 'Pix',
        warnings: [CaptureWarnings.household(50000, 'Ana Ribeiro')],
      ),
    ),
    (
      'De outro mês',
      'O comprovante de setembro entra em setembro: o aviso diz isso, para '
          'ninguém procurar o lançamento no mês de agora.',
      CaptureSample(
        cents: 4290,
        description: 'Posto Buriti',
        confidence: CajuiConfidenceLevel.high,
        category: 'Combustível',
        method: 'Débito',
        otherDay: 'seg., 28 de set.',
        warnings: [CaptureWarnings.otherMonth(28, 'setembro')],
      ),
    ),
  ];
}
