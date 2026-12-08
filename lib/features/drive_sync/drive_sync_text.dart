abstract final class DriveSyncText {
  static const title = 'Google Drive';
  static const setup =
      'Conecte sua conta Google para manter decks, progresso, conversas e '
      'configurações iguais em todos os seus aparelhos.';
  static const connect = 'Conectar Google Drive';
  static const reconnect = 'Reconectar Google Drive';
  static const disconnect = 'Desconectar';
  static const syncNow = 'Sincronizar agora';
  static const offline =
      'Sem conexão. Suas alterações serão sincronizadas quando a conexão voltar.';
  static const unavailable =
      'Não foi possível acessar o Drive. Tente novamente.';
  static const authRequired =
      'Autorize o acesso ao Google Drive para continuar.';
  static const wrongAccount =
      'Conecte a conta exibida abaixo ou desconecte para trocar.';
  static const upToDate = 'Tudo sincronizado.';

  static String received(int decks) => decks == 1
      ? '1 deck atualizado com outro aparelho.'
      : '$decks decks atualizados com outros aparelhos.';

  static String lastSynced(DateTime at) {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'Última sincronização: ${two(at.day)}/${two(at.month)} '
        'às ${two(at.hour)}:${two(at.minute)}';
  }
}
