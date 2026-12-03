import 'package:analyzer/dart/ast/ast.dart';
import 'package:code_metrics/src/violation.dart';

/// Toda tela tem as três peças do MVVM (ADR-033): a View, o ViewModel e o
/// estado, juntos na pasta da tela.
///
/// Existe porque a regra estava escrita e não era cobrada: 24 das 33 telas
/// liam a camada `application` direto e algumas gravavam pela própria tela.
/// A prova que dá para conferir pelo conteúdo é a View importar o ViewModel
/// da sua pasta — sem ele, ela teria de buscar os dados sozinha.
abstract final class MvvmRule {
  static final _scenePage = RegExp(
    r'/lib/src/features/\w+/presentation/(\w+)/(\w+)_page\.dart$',
  );

  /// A violação de [path], quando ele é a View de uma tela e não importa o
  /// ViewModel da mesma pasta.
  static List<Violation> check(String path, CompilationUnit unit) {
    final match = _scenePage.firstMatch(path);
    if (match == null || match.group(1) != match.group(2)) return const [];
    final scene = match.group(1)!;
    final imported = unit.directives.whereType<ImportDirective>().any(
      (d) => (d.uri.stringValue ?? '').endsWith(
        '/$scene/${scene}_view_model.dart',
      ),
    );
    if (imported) return const [];
    return [
      Violation(
        path: path,
        line: 1,
        rule: 'mvvm',
        message:
            'a tela não usa ${scene}_view_model.dart; a View só desenha o '
            'que o ViewModel da pasta entrega (ADR-033)',
      ),
    ];
  }
}
