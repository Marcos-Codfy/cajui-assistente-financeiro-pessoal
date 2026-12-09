import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As vozes que este app oferece, na ordem de Ajustes; a primeira é a
/// padrão (BL-144). No app de uso, a Cla vem primeiro e a Dora fica como
/// segunda opção. A demonstração troca por só a Dora: ela não tem servidor
/// nem chave, e a voz da Cla não pode ficar pública.
final jujuPersonasProvider = Provider<List<JujuPersona>>(
  (ref) => const [JujuPersona.cla, JujuPersona.dora],
);
