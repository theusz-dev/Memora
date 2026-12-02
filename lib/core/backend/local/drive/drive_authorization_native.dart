import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../contracts/deck_transfer_gateway.dart';

const _scope = 'https://www.googleapis.com/auth/drive.appdata';
const _webClientId = String.fromEnvironment('MEMORA_GOOGLE_WEB_CLIENT_ID');
const _iosClientId = String.fromEnvironment('MEMORA_GOOGLE_IOS_CLIENT_ID');

bool get driveAuthorizationConfigured => switch (defaultTargetPlatform) {
  TargetPlatform.android => _webClientId.isNotEmpty,
  TargetPlatform.iOS => _iosClientId.isNotEmpty,
  _ => false,
};

DeckTransferAuthorization createDriveAuthorization() =>
    _NativeDriveAuthorization();

class _NativeDriveAuthorization implements DeckTransferAuthorization {
  final _signIn = GoogleSignIn.instance;
  Future<void>? _initialization;
  GoogleSignInAccount? _account;

  Future<void> _initialize() => _initialization ??= _signIn.initialize(
    clientId: defaultTargetPlatform == TargetPlatform.iOS ? _iosClientId : null,
    serverClientId: _webClientId.isEmpty ? null : _webClientId,
  );

  @override
  Future<DeckTransferSession?> request({required bool interactive}) async {
    await _initialize();
    GoogleSignInAccount? account = _account;
    account ??= await _signIn.attemptLightweightAuthentication();
    if (account == null && interactive) {
      account = await _signIn.authenticate(scopeHint: const [_scope]);
    }
    if (account == null) {
      return null;
    }
    _account = account;

    final client = account.authorizationClient;
    final existing = await client.authorizationForScopes(const [_scope]);
    final authorization =
        existing ??
        (interactive ? await client.authorizeScopes(const [_scope]) : null);
    if (authorization == null) {
      return null;
    }

    return DeckTransferSession(
      accessToken: authorization.accessToken,
      accountId: account.id,
      email: account.email,
    );
  }

  @override
  Future<void> invalidate(String accessToken) async {
    await _account?.authorizationClient.clearAuthorizationToken(
      accessToken: accessToken,
    );
  }

  @override
  Future<void> clear() async {
    _account = null;
    if (_initialization != null) {
      await _signIn.signOut();
    }
  }
}
