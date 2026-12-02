abstract final class DriveSyncText {
  static const title = 'Google Drive';
  static const setup =
      'Conecte a mesma conta usada na Web para receber cards e disponibilizar os títulos dos seus decks na Web.';
  static const connect = 'Conectar Google Drive';
  static const reconnect = 'Reconectar Google Drive';
  static const disconnect = 'Desconectar';
  static const syncNow = 'Sincronizar agora';
  static const offline =
      'A lista de decks e os novos cards serão sincronizados quando a conexão voltar.';
  static const unavailable =
      'Não foi possível acessar o Drive. Tente novamente.';
  static const authRequired =
      'Autorize o acesso ao Google Drive para continuar.';
  static const wrongAccount =
      'Conecte a conta exibida abaixo ou desconecte para trocar.';
  static const invalidPackages =
      'Alguns envios do Drive não puderam ser lidos.';
  static const upToDate = 'Nenhum card novo no Drive.';
  static const publish = 'Enviar para o celular';
  static const publishHelp =
      'Envia o conteúdo do deck ao Google Drive. No celular, conecte a mesma conta.';
  static const published =
      'Enviado ao Drive. Abra o Memora no celular para receber.';

  static const syncWithGoogleDrive = 'Sincronizar com o Google Drive';
  static const catalogSynced = 'Lista de decks atualizada.';
  static const catalogUnavailable =
      'Não foi possível abrir a biblioteca do Drive. Tente novamente.';

  static String imported(int count) =>
      count == 1 ? '1 card recebido.' : '$count cards recebidos.';
}
