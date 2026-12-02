import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:memora/core/backend/local/drive/google_drive_deck_gateway.dart';

void main() {
  test(
    'reserves a private catalog ID and retries a committed creation',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return switch (request.method) {
          'GET' => http.Response('{"ids":["catalog-id"]}', 200),
          'POST' => http.Response('{}', 409),
          'PATCH' => http.Response('{}', 200),
          _ => throw StateError('Unexpected request'),
        };
      });
      addTearDown(client.close);
      final gateway = GoogleDriveDeckGateway(client);

      final id = await gateway.reserveCatalogId(accessToken: 'token');
      const payload = '{"version":1,"decks":[]}';
      expect(
        await gateway.saveCatalog(
          id,
          payload,
          accessToken: 'token',
          create: true,
        ),
        isTrue,
      );
      expect(requests.map((request) => request.method), [
        'GET',
        'POST',
        'PATCH',
      ]);
      expect(requests.first.url.path, '/drive/v3/files/generateIds');
      expect(requests.first.url.queryParameters['space'], 'appDataFolder');
      expect(requests[1].body, contains('"id":"catalog-id"'));
      expect(
        requests[1].body,
        contains('"name":"memora-deck-catalog-v1.json"'),
      );
      expect(requests[1].body, contains('"parents":["appDataFolder"]'));
      expect(requests.last.url.path, '/upload/drive/v3/files/catalog-id');
      expect(requests.last.url.queryParameters['uploadType'], 'media');
      expect(requests.last.body, payload);
      expect(
        requests.map((request) => request.headers['authorization']),
        everyElement('Bearer token'),
      );
    },
  );

  test('lists only catalogs, including results on later pages', () async {
    final pageTokens = <String?>[];
    final client = MockClient((request) async {
      final query = request.url.queryParameters;
      expect(query['spaces'], 'appDataFolder');
      expect(query['q'], contains("name = 'memora-deck-catalog-v1.json'"));
      expect(query['orderBy'], 'modifiedTime desc');
      final token = query['pageToken'];
      pageTokens.add(token);
      if (token == null) {
        return http.Response('{"nextPageToken":"next","files":[]}', 200);
      }
      return http.Response('{"files":[{"id":"catalog-id"}]}', 200);
    });
    addTearDown(client.close);

    expect(
      await GoogleDriveDeckGateway(
        client,
      ).listCatalogIds(accessToken: 'token').toList(),
      ['catalog-id'],
    );
    expect(pageTokens, [null, 'next']);
  });
}
