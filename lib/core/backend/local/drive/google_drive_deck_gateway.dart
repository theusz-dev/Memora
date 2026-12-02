import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../contracts/deck_transfer_gateway.dart';

class GoogleDriveDeckGateway implements DeckTransferGateway {
  GoogleDriveDeckGateway(this._client);

  static const _folder = 'appDataFolder';
  static const _packageName = 'memora-deck-transfer-v1.json';
  static const _catalogName = 'memora-deck-catalog-v1.json';
  static const _host = 'www.googleapis.com';
  static const _timeout = Duration(seconds: 30);

  final http.Client _client;

  @override
  Future<void> publish(String payload, {required String accessToken}) async {
    _check(await _createFile(_packageName, payload, accessToken));
  }

  @override
  Future<String> reserveCatalogId({required String accessToken}) async {
    final response = await _client
        .get(
          Uri.https(_host, '/drive/v3/files/generateIds', {
            'count': '1',
            'space': _folder,
          }),
          headers: _authorization(accessToken),
        )
        .timeout(_timeout);
    _check(response);
    return (_json(response)['ids'] as List).single as String;
  }

  @override
  Future<bool> saveCatalog(
    String id,
    String payload, {
    required String accessToken,
    required bool create,
  }) async {
    if (create) {
      final response = await _createFile(
        _catalogName,
        payload,
        accessToken,
        id: id,
      );
      if (response.statusCode != 409) {
        _check(response);
        return true;
      }
      // A criação com este ID já chegou ao Drive numa tentativa anterior.
    }

    final response = await _client
        .patch(
          Uri.https(
            _host,
            '/upload/drive/v3/files/${Uri.encodeComponent(id)}',
            {'uploadType': 'media'},
          ),
          headers: {
            ..._authorization(accessToken),
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: utf8.encode(payload),
        )
        .timeout(_timeout);
    if (response.statusCode == 404) {
      return false;
    }
    _check(response);
    return true;
  }

  Future<http.Response> _createFile(
    String name,
    String payload,
    String accessToken, {
    String? id,
  }) {
    // JSON cannot contain a literal CRLF in a string, so this MIME boundary
    // cannot appear at the start of a line inside either JSON part.
    const boundary = 'memora_deck_transfer';
    final metadata = jsonEncode({
      if (id != null) 'id': id,
      'name': name,
      'parents': [_folder],
      'mimeType': 'application/json',
    });
    final body =
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$metadata\r\n'
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$payload\r\n'
        '--$boundary--\r\n';

    return _client
        .post(
          Uri.https(_host, '/upload/drive/v3/files', {
            'uploadType': 'multipart',
            'fields': 'id',
          }),
          headers: {
            ..._authorization(accessToken),
            'Content-Type': 'multipart/related; boundary=$boundary',
          },
          body: utf8.encode(body),
        )
        .timeout(_timeout);
  }

  @override
  Stream<String> listPackageIds({required String accessToken}) =>
      _listIds(_packageName, accessToken, orderBy: 'createdTime');

  @override
  Stream<String> listCatalogIds({required String accessToken}) =>
      _listIds(_catalogName, accessToken, orderBy: 'modifiedTime desc');

  Stream<String> _listIds(
    String name,
    String accessToken, {
    required String orderBy,
  }) async* {
    String? pageToken;
    do {
      final response = await _client
          .get(
            Uri.https(_host, '/drive/v3/files', {
              'spaces': _folder,
              'q': "name = '$name' and trashed = false",
              'fields': 'nextPageToken,files(id)',
              'orderBy': orderBy,
              'pageSize': '100',
              if (pageToken != null) 'pageToken': pageToken,
            }),
            headers: _authorization(accessToken),
          )
          .timeout(_timeout);
      _check(response);
      final page = _json(response);
      for (final file in page['files'] as List? ?? const []) {
        yield (file as Map)['id'] as String;
      }
      pageToken = page['nextPageToken'] as String?;
    } while (pageToken != null);
  }

  @override
  Future<String> readPackage(String id, {required String accessToken}) async {
    final response = await _client
        .get(
          Uri.https(_host, '/drive/v3/files/${Uri.encodeComponent(id)}', {
            'alt': 'media',
          }),
          headers: _authorization(accessToken),
        )
        .timeout(_timeout);
    _check(response);
    return utf8.decode(response.bodyBytes);
  }

  Map<String, dynamic> _json(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

  Map<String, String> _authorization(String token) => {
    'Authorization': 'Bearer $token',
  };

  void _check(http.Response response) {
    if (response.statusCode == 401) {
      throw const DeckTransferAuthenticationRequired();
    }
    if (response.statusCode == 404) {
      throw const DeckTransferFileMissing();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Drive request failed (${response.statusCode})',
      );
    }
  }
}
