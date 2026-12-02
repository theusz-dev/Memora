import 'dart:async';

import 'package:google_identity_services_web/oauth2.dart' as gis;

import '../../contracts/deck_transfer_gateway.dart';

const _scopes = ['https://www.googleapis.com/auth/drive.appdata'];
const _clientId = String.fromEnvironment('MEMORA_GOOGLE_WEB_CLIENT_ID');

bool get driveAuthorizationConfigured => _clientId.isNotEmpty;

DeckTransferAuthorization createDriveAuthorization() =>
    _WebDriveAuthorization();

class _WebDriveAuthorization implements DeckTransferAuthorization {
  DeckTransferSession? _session;
  DateTime? _expiresAt;

  @override
  Future<DeckTransferSession?> request({required bool interactive}) async {
    final expiresAt = _expiresAt;
    if (expiresAt != null && DateTime.now().isBefore(expiresAt)) {
      return _session;
    }
    if (!interactive) {
      return null;
    }

    final result = Completer<gis.TokenResponse?>();
    final client = gis.oauth2.initTokenClient(
      gis.TokenClientConfig(
        client_id: _clientId,
        scope: _scopes,
        prompt: 'select_account',
        include_granted_scopes: false,
        callback: (response) {
          if (!result.isCompleted) result.complete(response);
        },
        error_callback: (_) {
          if (!result.isCompleted) result.complete(null);
        },
      ),
    );
    client.requestAccessToken();

    final response = await result.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () => null,
    );
    final token = response?.access_token;
    if (response == null ||
        token == null ||
        !gis.oauth2.hasGrantedAllScopes(response, _scopes)) {
      return null;
    }

    final seconds = response.expires_in ?? 0;
    _expiresAt = DateTime.now().add(Duration(seconds: seconds - 30));
    return _session = DeckTransferSession(accessToken: token);
  }

  @override
  Future<void> invalidate(String accessToken) async {
    if (_session?.accessToken == accessToken) {
      await clear();
    }
  }

  @override
  Future<void> clear() async {
    _session = null;
    _expiresAt = null;
  }
}
