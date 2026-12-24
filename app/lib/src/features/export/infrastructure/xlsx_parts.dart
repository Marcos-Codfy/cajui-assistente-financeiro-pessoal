/// As partes fixas de um arquivo `.xlsx` (Office Open XML): o índice de
/// tipos, as relações, a pasta de trabalho e os estilos.
///
/// Um `.xlsx` é um zip de XMLs. Escrevê-lo aqui, em vez de puxar uma
/// biblioteca de planilha, custa cem linhas e dá controle do que importa: o
/// formato de real, a data brasileira e o negrito dos títulos.
abstract final class XlsxParts {
  /// A primeira linha de todo XML do arquivo.
  static const declaration =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';

  /// O índice de tipos, com uma entrada para cada uma das [sheets] abas.
  static String contentTypes(int sheets) {
    const sheet =
        'application/vnd.openxmlformats-officedocument.spreadsheetml.'
        'worksheet+xml';
    final overrides = [
      for (var i = 1; i <= sheets; i++)
        '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="$sheet"/>',
    ];
    return '''
$declaration
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
${overrides.join('\n')}
</Types>''';
  }

  /// A relação da raiz com a pasta de trabalho.
  static const String rootRels =
      '''
$declaration
<Relationships xmlns="$_relsNs">
<Relationship Id="rId1" Type="$_docNs/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''';

  /// A pasta de trabalho, com as abas [names], na ordem.
  static String workbook(List<String> names) {
    final sheets = [
      for (final (i, name) in names.indexed)
        '<sheet name="${escape(name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>',
    ];
    return '''
$declaration
<workbook xmlns="$_mainNs" xmlns:r="$_docNs">
<sheets>${sheets.join()}</sheets>
</workbook>''';
  }

  /// As relações da pasta de trabalho com as [sheets] abas e os estilos.
  static String workbookRels(int sheets) {
    final links = [
      for (var i = 1; i <= sheets; i++)
        '<Relationship Id="rId$i" Type="$_docNs/worksheet" Target="worksheets/sheet$i.xml"/>',
    ];
    return '''
$declaration
<Relationships xmlns="$_relsNs">
${links.join('\n')}
<Relationship Id="rId${sheets + 1}" Type="$_docNs/styles" Target="styles.xml"/>
</Relationships>''';
  }

  /// Os estilos. A ordem de `cellXfs` é a do enum `XlsxStyle`: o formato
  /// 164 é o real, com o sinal antes do "R$"; o 165, a data brasileira. As
  /// cores são as da marca: terracota nos títulos, areia nos cabeçalhos,
  /// verde no saldo positivo e barro no negativo. O estilo "Normal" no fim é o que todo
  /// leitor espera achar; sem ele, há leitor que avisa e aplica um padrão
  /// próprio.
  static const String styles =
      '''
$declaration
<styleSheet xmlns="$_mainNs">
<numFmts count="2">
<numFmt numFmtId="164" formatCode="&quot;R\$&quot;\\ #,##0.00;\\-&quot;R\$&quot;\\ #,##0.00"/>
<numFmt numFmtId="165" formatCode="dd/mm/yyyy"/>
</numFmts>
<fonts count="9">
<font><sz val="11"/><name val="Calibri"/></font>
<font><b/><sz val="11"/><name val="Calibri"/></font>
<font><b/><sz val="20"/><color rgb="FFB5401F"/><name val="Calibri"/></font>
<font><sz val="10"/><color rgb="FF6B625C"/><name val="Calibri"/></font>
<font><b/><sz val="12"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
<font><b/><sz val="16"/><color rgb="FF2B2522"/><name val="Calibri"/></font>
<font><b/><sz val="16"/><color rgb="FF2E6B57"/><name val="Calibri"/></font>
<font><b/><sz val="16"/><color rgb="FFB5401F"/><name val="Calibri"/></font>
<font><i/><sz val="10"/><color rgb="FF6B625C"/><name val="Calibri"/></font>
</fonts>
<fills count="5">
<fill><patternFill patternType="none"/></fill>
<fill><patternFill patternType="gray125"/></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFB5401F"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFF4ECE1"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFFBF7F2"/><bgColor indexed="64"/></patternFill></fill>
</fills>
<borders count="3">
<border><left/><right/><top/><bottom/><diagonal/></border>
<border><left/><right/><top/><bottom style="thin"><color rgb="FFD9CBBB"/></bottom><diagonal/></border>
<border><left/><right/><top style="thin"><color rgb="FF2B2522"/></top><bottom/><diagonal/></border>
</borders>
<cellStyleXfs count="1"><xf/></cellStyleXfs>
<cellXfs count="23">
<xf/>
<xf fontId="1" applyFont="1"/>
<xf numFmtId="164" applyNumberFormat="1"/>
<xf numFmtId="164" fontId="1" applyNumberFormat="1" applyFont="1"/>
<xf numFmtId="165" applyNumberFormat="1"/>
<xf numFmtId="1" applyNumberFormat="1"/>
<xf numFmtId="9" applyNumberFormat="1"/>
<xf fontId="2" applyFont="1"/>
<xf fontId="3" applyFont="1"/>
<xf fontId="4" fillId="2" applyFont="1" applyFill="1"><alignment vertical="center"/></xf>
<xf fontId="1" fillId="3" borderId="1" applyFont="1" applyFill="1" applyBorder="1"/>
<xf fontId="3" applyFont="1"><alignment vertical="center"/></xf>
<xf numFmtId="164" fontId="5" applyNumberFormat="1" applyFont="1"/>
<xf numFmtId="9" fontId="5" applyNumberFormat="1" applyFont="1"/>
<xf fillId="4" applyFill="1"/>
<xf numFmtId="164" fillId="4" applyNumberFormat="1" applyFill="1"/>
<xf numFmtId="165" fillId="4" applyNumberFormat="1" applyFill="1"/>
<xf numFmtId="164" fontId="6" applyNumberFormat="1" applyFont="1"/>
<xf numFmtId="164" fontId="7" applyNumberFormat="1" applyFont="1"/>
<xf fontId="1" borderId="2" applyFont="1" applyBorder="1"/>
<xf numFmtId="164" fontId="1" borderId="2" applyNumberFormat="1" applyFont="1" applyBorder="1"/>
<xf numFmtId="9" fontId="1" borderId="2" applyNumberFormat="1" applyFont="1" applyBorder="1"/>
<xf fontId="8" applyFont="1"><alignment wrapText="1" vertical="top"/></xf>
</cellXfs>
<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';

  /// Quantos estilos `styles` define: o teste confere com `XlsxStyle`.
  static const styleCount = 23;

  /// O espaço de nomes das planilhas.
  static const String mainNs = _mainNs;

  /// [text] seguro dentro de XML. Os caracteres de controle que o XML 1.0
  /// não aceita nem como referência saem antes: uma descrição colada com um
  /// deles fazia o Excel recusar o arquivo inteiro.
  static String escape(String text) => text
      .replaceAll(_illegal, '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static final _illegal = RegExp('[\u0000-\u0008\u000B\u000C\u000E-\u001F￾￿]');

  static const _mainNs =
      'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  static const _relsNs =
      'http://schemas.openxmlformats.org/package/2006/relationships';
  static const _docNs =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
}
