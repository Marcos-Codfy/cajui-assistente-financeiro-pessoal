import 'dart:io';

import 'package:api_contract/api_contract.dart';
import 'package:server/src/http/error_response.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// As vozes extras da Juju (BL-144): o pacote de uma voz treinada a partir
/// da gravação de uma pessoa de verdade, que autorizou o uso só neste app.
///
/// Por isso o pacote não mora num release público, como o Kokoro: fica numa
/// pasta da VM, fora do repositório, e só desce para quem passou pela chave
/// de acesso — esta rota está atrás da autenticação, como todo o `/v1`.
final class VoiceRoutes {
  /// Cria a rota sobre a pasta [directory]; `null` num servidor sem vozes
  /// extras, e aí toda voz pedida "não existe".
  const new({required this.directory});

  /// Onde ficam os pacotes, um `<nome>.tar.bz2` por voz.
  final Directory? directory;

  /// Só letras minúsculas: o nome vira caminho de arquivo, e um ".." ou uma
  /// barra levariam a leitura para fora da pasta.
  static final _name = RegExp(r'^[a-z]{2,20}$');

  /// O roteador, montado em `/v1`.
  Router get router => Router()..get('/voices/<name>', _voice);

  Response _voice(Request request, String name) {
    final file = _file(name);
    if (file == null) return Responses.error(request, ErrorCode.req02);
    return Response.ok(
      file.openRead(),
      headers: {
        'content-type': 'application/octet-stream',
        'content-length': '${file.lengthSync()}',
        // O pacote é da pessoa da voz: nenhum intermediário guarda cópia.
        'cache-control': 'no-store',
      },
    );
  }

  File? _file(String name) {
    final dir = directory;
    if (dir == null || !_name.hasMatch(name)) return null;
    final file = File('${dir.path}${Platform.pathSeparator}$name.tar.bz2');
    return file.existsSync() ? file : null;
  }
}
