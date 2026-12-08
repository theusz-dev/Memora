import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../contracts/deck_transfer_gateway.dart';

class GoogleDriveDeckGateway implements DeckTransferGateway {
  GoogleDriveDeckGateway(this._client);

  static const _folder = 'appDataFolder';
  static const _packageName = 'memora-deck-transfer-v1.json';
  static const _catalogName = 'memora-deck-catalog-v1.json';
  // Os arquivos de sincronização têm nomes diferentes (instalação e deck),
  // então a listagem os encontra por esta propriedade, e não pelo nome.
  static const _snapshotTag = 'memora';
  static const _snapshotTagValue = 'sync-v1';
  static const _host = 'www.googleapis.com';
  static const _timeout = Duration(seconds: 30);

  final http.Client _client;

  @override
  Future<String> reserveFileId({required String accessToken}) async {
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
  Future<bool> saveSnapshot(
    String id,
    List<int> content, {
    required String name,
    required String accessToken,
    required bool create,
  }) async {
    if (create) {
      // Cria só os metadados e envia o conteúdo depois: o gzip é binário e
      // poderia conter a fronteira de um corpo multipart.
      final response = await _client
          .post(
            Uri.https(_host, '/drive/v3/files', {'fields': 'id'}),
            headers: {
              ..._authorization(accessToken),
              'Content-Type': 'application/json; charset=UTF-8',
            },
            body: jsonEncode({
              'id': id,
              'name': name,
              'parents': [_folder],
              'mimeType': 'application/gzip',
              'appProperties': {_snapshotTag: _snapshotTagValue},
            }),
          )
          .timeout(_timeout);
      // 409: a criação já chegou ao Drive numa tentativa anterior.
      if (response.statusCode != 409) {
        _check(response);
      }
    }
    return _upload(id, content, 'application/gzip', accessToken);
  }

  /// Returns false when the file is no longer present.
  Future<bool> _upload(
    String id,
    List<int> content,
    String contentType,
    String accessToken,
  ) async {
    final response = await _client
        .patch(
          Uri.https(
            _host,
            '/upload/drive/v3/files/${Uri.encodeComponent(id)}',
            {'uploadType': 'media'},
          ),
          headers: {
            ..._authorization(accessToken),
            'Content-Type': contentType,
          },
          body: content,
        )
        .timeout(_timeout);
    if (response.statusCode == 404) {
      return false;
    }
    _check(response);
    return true;
  }

  @override
  Stream<String> listPackageIds({required String accessToken}) => _listFiles(
    "name = '$_packageName'",
    accessToken,
    orderBy: 'createdTime',
  ).map((file) => file['id'] as String);

  @override
  Stream<String> listCatalogIds({required String accessToken}) => _listFiles(
    "name = '$_catalogName'",
    accessToken,
    orderBy: 'modifiedTime desc',
  ).map((file) => file['id'] as String);

  @override
  Stream<SyncSnapshotFile> listSnapshots({required String accessToken}) =>
      _listFiles(
        "appProperties has { key='$_snapshotTag' and "
        "value='$_snapshotTagValue' }",
        accessToken,
        orderBy: 'createdTime',
      ).map(
        (file) => (
          id: file['id'] as String,
          checksum: file['md5Checksum'] as String? ?? '',
        ),
      );

  Stream<Map<String, dynamic>> _listFiles(
    String query,
    String accessToken, {
    required String orderBy,
  }) async* {
    String? pageToken;
    do {
      final response = await _client
          .get(
            Uri.https(_host, '/drive/v3/files', {
              'spaces': _folder,
              'q': '$query and trashed = false',
              'fields': 'nextPageToken,files(id,md5Checksum)',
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
        yield file as Map<String, dynamic>;
      }
      pageToken = page['nextPageToken'] as String?;
    } while (pageToken != null);
  }

  @override
  Future<String> readFile(String id, {required String accessToken}) async =>
      utf8.decode(await readSnapshot(id, accessToken: accessToken));

  @override
  Future<List<int>> readSnapshot(
    String id, {
    required String accessToken,
  }) async {
    final response = await _client
        .get(
          Uri.https(_host, '/drive/v3/files/${Uri.encodeComponent(id)}', {
            'alt': 'media',
          }),
          headers: _authorization(accessToken),
        )
        .timeout(_timeout);
    _check(response);
    return response.bodyBytes;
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
