/// Os erros da captura, com o texto de `docs/spec/error-catalog.md` já com
/// os valores no lugar — o mesmo que o app tira de `error_texts.g.dart`.
///
/// O texto vem inteiro, num bloco só, como o app o mostra: o catálogo não
/// separa "o que houve" de "o que fazer", e a réplica não inventa a divisão.
enum CaptureError {
  /// A leitura não achou texto.
  unreadable(
    'Sem texto legível',
    'E-CAPT-01',
    'Não consegui ler este comprovante: a imagem ficou escura ou pequena '
        'demais para o texto aparecer. O arquivo está guardado.',
    ['Tirar outra foto', 'Digitar os dados'],
  ),

  /// O arquivo não é de um tipo que o app lê.
  invalidFile(
    'Arquivo inválido',
    'E-CAPT-02',
    'Este arquivo não é uma imagem, um PDF nem um texto. O Cajui lê JPEG, '
        'PNG, WebP, PDF e texto.',
    ['Escolher outro'],
  ),

  /// O arquivo passa do limite de tamanho.
  tooLarge(
    'Arquivo grande demais',
    'E-CAPT-03',
    'Este arquivo tem 22 MB e o limite é 15 MB. Um print da tela do '
        'comprovante resolve.',
    ['Escolher outro'],
  ),

  /// PDF protegido por senha.
  lockedPdf(
    'PDF com senha',
    'E-CAPT-04',
    'Este PDF está protegido por senha, e o Cajui não abre arquivo '
        'protegido. Um print da página com o valor resolve.',
    ['Escolher outro', 'Digitar os dados'],
  ),

  /// O app de origem não liberou o arquivo.
  noPermission(
    'Sem permissão de leitura',
    'E-CAPT-05',
    'O app de origem não liberou o arquivo. Tente compartilhar de novo, ou '
        'salve o comprovante na galeria e compartilhe de lá.',
    ['Entendi'],
  ),

  /// Não há espaço no aparelho para guardar o arquivo.
  storageFull(
    'Armazenamento cheio',
    'E-CAPT-06',
    'Não há espaço no aparelho para guardar o comprovante (faltam cerca de '
        '4 MB). Nada foi perdido: ele continua no app de origem.',
    ['Abrir armazenamento', 'Digitar os dados'],
  ),

  /// Uma página não ficou pronta a tempo.
  timedOut(
    'Leitura demorada',
    'E-CAPT-07',
    'Não consegui ler esta página a tempo. O comprovante está guardado.',
    ['Tentar de novo', 'Digitar o valor'],
  );

  new(this.label, this.code, this.message, this.actions);

  /// O nome do estado no seletor.
  final String label;

  /// O código do catálogo.
  final String code;

  /// O texto do catálogo, já preenchido.
  final String message;

  /// As saídas, na ordem do catálogo.
  final List<String> actions;
}
