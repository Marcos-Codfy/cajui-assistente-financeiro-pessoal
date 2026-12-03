import 'package:cajui/src/features/receipts/presentation/read_text/read_text_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O que a tela recebe ao abrir: o texto lido e, se houver, o que as regras
/// entenderam dele.
typedef ReadTextRequest = ({String text, EntryProposal? proposal});

/// O ViewModel de "Ver o que foi lido" (ADR-002, RN-735).
///
/// Pede ao domínio o texto arrumado em linhas e a versão mascarada, que é a
/// única que sai do aparelho. A tela só desenha as seções.
class ReadTextViewModel extends Notifier<ReadTextState> {
  /// Cria o ViewModel para o pedido de abertura da tela.
  new(this._request);

  final ReadTextRequest _request;

  @override
  ReadTextState build() {
    final text = _request.text;
    return ReadTextReady(
      text: text,
      readable: ReceiptLayout.readable(text),
      redacted: ReceiptLayout.readable(PiiRedactor.redact(text)),
      proposal: _request.proposal,
    );
  }
}

/// O ViewModel de "Ver o que foi lido", um por texto. Descartado ao fechar
/// a tela.
final NotifierProviderFamily<ReadTextViewModel, ReadTextState, ReadTextRequest>
readTextViewModelProvider = NotifierProvider.autoDispose.family(
  ReadTextViewModel.new,
);
