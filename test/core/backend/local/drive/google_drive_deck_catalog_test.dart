import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:memora/core/backend/local/drive/google_drive_deck_gateway.dart';

void main() {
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
