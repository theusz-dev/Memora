abstract interface class DeckTransferGateway {
  /// Packages from the retired Web → phone transfer, read once by the
  /// migration to full sync.
  Stream<String> listPackageIds({required String accessToken});

  /// Deck catalogs from the retired phone → Web listing, read once by the
  /// migration to full sync.
  Stream<String> listCatalogIds({required String accessToken});

  Future<String> readFile(String id, {required String accessToken});

  /// Reserves an ID so a retried creation reuses it instead of duplicating.
  Future<String> reserveFileId({required String accessToken});

  /// Writes one of this installation's sync snapshots.
  ///
  /// [name] is only used when the file is created. Returns false when an
  /// existing snapshot is no longer present.
  Future<bool> saveSnapshot(
    String id,
    List<int> content, {
    required String name,
    required String accessToken,
    required bool create,
  });

  /// Lists every installation's sync snapshots, this one's included.
  Stream<SyncSnapshotFile> listSnapshots({required String accessToken});

  Future<List<int>> readSnapshot(String id, {required String accessToken});
}

/// A sync snapshot stored in Drive.
///
/// [checksum] changes whenever the content does, so an unchanged snapshot
/// does not need to be downloaded again.
typedef SyncSnapshotFile = ({String id, String checksum});

abstract interface class DeckTransferAuthorization {
  Future<DeckTransferSession?> request({required bool interactive});

  Future<void> clear();

  Future<void> invalidate(String accessToken);
}

class DeckTransferSession {
  const DeckTransferSession({
    required this.accessToken,
    this.accountId,
    this.email,
  });

  final String accessToken;
  final String? accountId;
  final String? email;
}

class DeckTransferAuthenticationRequired implements Exception {
  const DeckTransferAuthenticationRequired();
}

class DeckTransferFileMissing implements Exception {
  const DeckTransferFileMissing();
}
