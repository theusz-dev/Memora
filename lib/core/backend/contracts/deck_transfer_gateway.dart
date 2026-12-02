abstract interface class DeckTransferGateway {
  Future<void> publish(String payload, {required String accessToken});

  Stream<String> listPackageIds({required String accessToken});

  Future<String> readPackage(String id, {required String accessToken});

  Future<String> reserveCatalogId({required String accessToken});

  /// Returns false when an existing catalog is no longer present.
  Future<bool> saveCatalog(
    String id,
    String payload, {
    required String accessToken,
    required bool create,
  });

  Stream<String> listCatalogIds({required String accessToken});
}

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
