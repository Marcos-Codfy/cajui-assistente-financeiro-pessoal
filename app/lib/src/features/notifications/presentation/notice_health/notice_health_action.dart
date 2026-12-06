/// O botão principal da tela "Leitura das notificações", conforme o estado
/// da leitura (BL-134).
enum NoticeHealthAction {
  /// Dar o acesso às notificações.
  grant,

  /// Religar o leitor que o sistema derrubou.
  rebind,
}
