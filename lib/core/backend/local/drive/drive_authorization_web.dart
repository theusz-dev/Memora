import 'dart:async';
import 'dart:convert';

import 'package:google_identity_services_web/oauth2.dart' as gis;
import 'package:http/http.dart' as http;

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

    final user = await _user(token);
    if (user == null) {
      return null;
    }

    final seconds = response.expires_in ?? 0;
    _expiresAt = DateTime.now().add(Duration(seconds: seconds - 30));
    return _session = DeckTransferSession(
      accessToken: token,
      accountId: user.id,
      email: user.email,
    );
  }

  /// Identifica a conta: o token do navegador não diz de quem é, e a
  /// sincronização guarda o estado por conta.
  Future<({String id, String email})?> _user(String token) async {
    try {
      final response = await http
          .get(
            Uri.https('www.googleapis.com', '/drive/v3/about', {
              'fields': 'user(permissionId,emailAddress)',
            }),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        return null;
      }
      final user =
          (jsonDecode(response.body) as Map<String, dynamic>)['user'] as Map;
      return (
        id: user['permissionId'] as String,
        email: user['emailAddress'] as String,
      );
    } catch (_) {
      return null;
    }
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
