import 'package:http/http.dart';
import 'package:shelf/shelf.dart' as shelf;

/// Um cliente HTTP que entrega cada pedido direto a um servidor shelf no
/// mesmo processo, sem abrir porta nem passar pela rede.
///
/// É assim que o app de demonstração fala com o servidor que leva dentro:
/// o pedido sai do `CajuiApi` igual ao da produção e chega às mesmas rotas,
/// com os mesmos middlewares. Sem socket, o Android não precisa liberar
/// tráfego sem TLS, e nada fica exposto para outro app do aparelho.
final class InProcessClient extends BaseClient {
  /// Cria o cliente que entrega cada pedido ao tratador shelf dado.
  new(this._handler);

  final shelf.Handler _handler;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final body = await request.finalize().toBytes();
    final response = await _handler(
      shelf.Request(
        request.method,
        request.url,
        headers: request.headers,
        body: body,
      ),
    );
    return StreamedResponse(
      response.read(),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}
