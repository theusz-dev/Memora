import 'package:memora/core/backend/contracts/deck_transfer_gateway.dart';
import 'package:memora/features/drive_sync/sync_snapshot.dart';

/// Drive em memória, compartilhado pelos aparelhos do teste.
class FakeDrive implements DeckTransferGateway {
  final files = <String, ({String name, List<int> content})>{};
  var writes = 0;
  var reads = 0;
  var _ids = 0;

  @override
  Future<String> reserveFileId({required String accessToken}) async =>
      'file-${_ids++}';

  @override
  Future<bool> saveSnapshot(
    String id,
    List<int> content, {
    required String name,
    required String accessToken,
    required bool create,
  }) async {
    final existing = files[id];
    if (existing == null && !create) {
      return false;
    }
    writes += 1;
    files[id] = (name: existing?.name ?? name, content: content);
    return true;
  }

  @override
  Stream<SyncSnapshotFile> listSnapshots({required String accessToken}) =>
      Stream.fromIterable([
        for (final MapEntry(:key, :value) in files.entries)
          (id: key, checksum: snapshotHash(value.content)),
      ]);

  @override
  Future<List<int>> readSnapshot(
    String id, {
    required String accessToken,
  }) async {
    reads += 1;
    final file = files[id];
    if (file == null) {
      throw const DeckTransferFileMissing();
    }
    return file.content;
  }

  /// Arquivos dos fluxos antigos: pacotes Web → celular e catálogos.
  final packages = <String, String>{};
  final catalogs = <String, String>{};

  @override
  Stream<String> listPackageIds({required String accessToken}) =>
      Stream.fromIterable(packages.keys);

  @override
  Stream<String> listCatalogIds({required String accessToken}) =>
      Stream.fromIterable(catalogs.keys);

  @override
  Future<String> readFile(String id, {required String accessToken}) async {
    final file = packages[id] ?? catalogs[id];
    if (file == null) {
      throw const DeckTransferFileMissing();
    }
    return file;
  }
}
