import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:memora/core/backend/local/drive/google_drive_deck_gateway.dart';

void main() {
  const content = [0x1f, 0x8b, 0x08, 0x00, 0xff];

  test('creates the metadata, then uploads the binary content', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response('{"id":"snapshot-id"}', 200);
    });
    addTearDown(client.close);

    expect(
      await GoogleDriveDeckGateway(client).saveSnapshot(
        'snapshot-id',
        content,
        name: 'memora-sync-v1_abc_deck.json',
        accessToken: 'token',
        create: true,
      ),
      isTrue,
    );
    expect(requests.map((request) => request.method), ['POST', 'PATCH']);

    final metadata = jsonDecode(requests.first.body) as Map<String, dynamic>;
    expect(requests.first.url.path, '/drive/v3/files');
    expect(metadata, {
      'id': 'snapshot-id',
      'name': 'memora-sync-v1_abc_deck.json',
      'parents': ['appDataFolder'],
      'mimeType': 'application/gzip',
      'appProperties': {'memora': 'sync-v1'},
    });

    expect(requests.last.url.path, '/upload/drive/v3/files/snapshot-id');
    expect(requests.last.url.queryParameters['uploadType'], 'media');
    expect(requests.last.headers['content-type'], 'application/gzip');
    expect(requests.last.bodyBytes, content);
  });

  test('uploads anyway when an earlier creation already arrived', () async {
    final client = MockClient((request) async {
      return http.Response('{}', request.method == 'POST' ? 409 : 200);
    });
    addTearDown(client.close);

    expect(
      await GoogleDriveDeckGateway(client).saveSnapshot(
        'snapshot-id',
        content,
        name: 'memora-sync-v1_abc_deck.json',
        accessToken: 'token',
        create: true,
      ),
      isTrue,
    );
  });

  test('reports a deleted snapshot so the caller can recreate it', () async {
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/upload/drive/v3/files/gone');
      return http.Response('{}', 404);
    });
    addTearDown(client.close);

    expect(
      await GoogleDriveDeckGateway(client).saveSnapshot(
        'gone',
        content,
        name: 'memora-sync-v1_abc_deck.json',
        accessToken: 'token',
        create: false,
      ),
      isFalse,
    );
  });

  test('lists tagged snapshots with checksums across pages', () async {
    final client = MockClient((request) async {
      final query = request.url.queryParameters;
      expect(query['spaces'], 'appDataFolder');
      expect(
        query['q'],
        "appProperties has { key='memora' and value='sync-v1' } "
        'and trashed = false',
      );
      expect(query['fields'], contains('md5Checksum'));
      if (query['pageToken'] == null) {
        return http.Response(
          '{"nextPageToken":"next","files":[{"id":"a","md5Checksum":"1"}]}',
          200,
        );
      }
      return http.Response('{"files":[{"id":"b","md5Checksum":"2"}]}', 200);
    });
    addTearDown(client.close);

    expect(
      await GoogleDriveDeckGateway(
        client,
      ).listSnapshots(accessToken: 'token').toList(),
      [(id: 'a', checksum: '1'), (id: 'b', checksum: '2')],
    );
  });

  test('reads snapshot bytes unchanged', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/drive/v3/files/a');
      expect(request.url.queryParameters['alt'], 'media');
      return http.Response.bytes(content, 200);
    });
    addTearDown(client.close);

    expect(
      await GoogleDriveDeckGateway(
        client,
      ).readSnapshot('a', accessToken: 'token'),
      content,
    );
  });
}
