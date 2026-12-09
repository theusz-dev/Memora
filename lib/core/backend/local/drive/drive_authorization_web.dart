import 'dart:async';
import 'dart:convert';

import 'package:google_identity_services_web/oauth2.dart' as gis;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../contracts/deck_transfer_gateway.dart';

const _scopes = ['https://www.googleapis.com/auth/drive.appdata'];
const _clientId = String.fromEnvironment('MEMORA_GOOGLE_WEB_CLIENT_ID');

// O token da Web não renova sozinho. Guardá-lo deixa reabrir o site sem
// reconectar enquanto ele vale (~1 h); o e-mail evita o seletor de conta.
const _sessionKey = 'drive_web_session';
const _hintKey = 'drive_web_login_hint';

bool get driveAuthorizationConfigured => _clientId.isNotEmpty;

DeckTransferAuthorization createDriveAuthorization() =>
    _WebDriveAuthorization();

class _WebDriveAuthorization implements DeckTransferAuthorization {
  DeckTransferSession? _session;
  DateTime? _expiresAt;

  @override
  Future<DeckTransferSession?> request({required bool interactive}) async {
    final prefs = await SharedPreferences.getInstance();
    if (_session == null) {
      _restore(prefs);
    }
    final expiresAt = _expiresAt;
    if (expiresAt != null && DateTime.now().isBefore(expiresAt)) {
      return _session;
    }
    if (!interactive) {
      return null;
    }

    final hint = prefs.getString(_hintKey);

    final result = Completer<gis.TokenResponse?>();
    final client = gis.oauth2.initTokenClient(
      gis.TokenClientConfig(
        client_id: _clientId,
        scope: _scopes,
        // Com a conta conhecida, o Google autoriza sem o seletor de conta.
        prompt: hint == null ? 'select_account' : '',
        login_hint: hint,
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
    final expiry = DateTime.now().add(Duration(seconds: seconds - 30));
    _expiresAt = expiry;
    await prefs.setStringList(_sessionKey, [
      token,
      '${expiry.millisecondsSinceEpoch}',
      user.id,
      user.email,
    ]);
    await prefs.setString(_hintKey, user.email);
    return _session = DeckTransferSession(
      accessToken: token,
      accountId: user.id,
      email: user.email,
    );
  }

  void _restore(SharedPreferences prefs) {
    final saved = prefs.getStringList(_sessionKey);
    final millis = saved == null || saved.length != 4
        ? null
        : int.tryParse(saved[1]);
    if (saved == null || millis == null) {
      return;
    }
    _expiresAt = DateTime.fromMillisecondsSinceEpoch(millis);
    _session = DeckTransferSession(
      accessToken: saved[0],
      accountId: saved[2],
      email: saved[3],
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
      await _forgetSession();
    }
  }

  /// Desconectar esquece também a conta, para permitir trocar de conta.
  @override
  Future<void> clear() async {
    await _forgetSession();
    await (await SharedPreferences.getInstance()).remove(_hintKey);
  }

  Future<void> _forgetSession() async {
    _session = null;
    _expiresAt = null;
    await (await SharedPreferences.getInstance()).remove(_sessionKey);
  }
}
