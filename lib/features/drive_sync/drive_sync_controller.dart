import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend/contracts/deck_transfer_gateway.dart';
import '../../core/backend/gateway_providers.dart';
import '../../core/storage/preferences_provider.dart';
import '../../core/utils/connectivity_service.dart';
import 'drive_sync_repository.dart';
import 'drive_sync_text.dart';

final driveSyncControllerProvider =
    NotifierProvider<DriveSyncController, DriveSyncState>(
      DriveSyncController.new,
    );

typedef LinkedDriveAccount = ({String id, String email});

class DriveSyncState {
  const DriveSyncState({
    this.account,
    this.busy = false,
    this.needsAuthorization = false,
    this.message,
  });

  final LinkedDriveAccount? account;
  final bool busy;
  final bool needsAuthorization;
  final String? message;
}

class DriveSyncController extends Notifier<DriveSyncState> {
  static const _accountKey = 'linked_drive_account';
  var _syncAgain = false;

  @override
  DriveSyncState build() {
    final values = ref
        .watch(sharedPreferencesProvider)
        .getStringList(_accountKey);
    return DriveSyncState(
      account: values?.length == 2 ? (id: values![0], email: values[1]) : null,
    );
  }

  Future<void> connect() => _sync(interactive: true, showStatus: true);

  Future<void> sync({bool showStatus = false}) async {
    if (state.account == null || state.needsAuthorization) {
      return;
    }
    if (state.busy) {
      _syncAgain = true;
      return;
    }
    await _sync(interactive: false, showStatus: showStatus);
  }

  Future<void> disconnect() async {
    if (state.busy) {
      return;
    }

    _syncAgain = false;
    final account = state.account;
    state = DriveSyncState(account: account, busy: true);
    try {
      await ref.read(deckTransferAuthorizationProvider).clear();
      if (!await ref.read(sharedPreferencesProvider).remove(_accountKey)) {
        throw StateError('Could not remove Drive account');
      }
      state = const DriveSyncState();
    } catch (_) {
      state = DriveSyncState(
        account: account,
        message: DriveSyncText.unavailable,
      );
    }
  }

  Future<void> _sync({
    required bool interactive,
    required bool showStatus,
  }) async {
    if (state.busy || (state.needsAuthorization && !interactive)) {
      return;
    }

    var account = state.account;
    state = DriveSyncState(account: account, busy: true);
    final authorization = ref.read(deckTransferAuthorizationProvider);
    DeckTransferSession? session;
    try {
      if (!await ref.read(connectivityServiceProvider).isOnline()) {
        state = DriveSyncState(
          account: account,
          message: showStatus ? DriveSyncText.offline : null,
        );
        return;
      }

      session = await authorization.request(interactive: interactive);
      final accountId = session?.accountId;
      final email = session?.email;
      if (session == null || accountId == null || email == null) {
        state = DriveSyncState(
          account: account,
          needsAuthorization: true,
          message: DriveSyncText.authRequired,
        );
        return;
      }

      if (account != null && account.id != accountId) {
        state = DriveSyncState(
          account: account,
          needsAuthorization: true,
          message: DriveSyncText.wrongAccount,
        );
        return;
      }

      if (account == null) {
        final saved = await ref.read(sharedPreferencesProvider).setStringList(
          _accountKey,
          [accountId, email],
        );
        if (!saved) {
          throw StateError('Could not save Drive account');
        }
        account = (id: accountId, email: email);
      }

      final repository = ref.read(driveSyncRepositoryProvider);
      final result = await repository.pull(
        accessToken: session.accessToken,
        accountId: accountId,
      );
      await repository.publishCatalog(
        accessToken: session.accessToken,
        accountId: accountId,
        force: showStatus,
      );
      state = DriveSyncState(
        account: account,
        message: result.hasInvalidPackages
            ? DriveSyncText.invalidPackages
            : result.cards > 0
            ? DriveSyncText.imported(result.cards)
            : showStatus
            ? DriveSyncText.upToDate
            : null,
      );
    } on DeckTransferAuthenticationRequired {
      if (session != null) {
        try {
          await authorization.invalidate(session.accessToken);
        } catch (_) {
          // A próxima autorização interativa continua disponível.
        }
      }
      state = DriveSyncState(
        account: account,
        needsAuthorization: true,
        message: DriveSyncText.authRequired,
      );
    } catch (_) {
      state = DriveSyncState(
        account: account,
        message: DriveSyncText.unavailable,
      );
    } finally {
      if (_syncAgain) {
        _syncAgain = false;
        if (ref.mounted) {
          unawaited(sync());
        }
      }
    }
  }
}
