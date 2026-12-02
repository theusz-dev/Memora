import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/contracts/deck_transfer_gateway.dart';
import '../../../core/backend/gateway_providers.dart';
import '../../../core/widgets/app_button.dart';
import '../drive_sync_repository.dart';
import '../drive_sync_text.dart';

class DriveCatalogButton extends ConsumerStatefulWidget {
  const DriveCatalogButton({super.key, this.onSynced});

  final VoidCallback? onSynced;

  @override
  ConsumerState<DriveCatalogButton> createState() => _DriveCatalogButtonState();
}

class _DriveCatalogButtonState extends ConsumerState<DriveCatalogButton> {
  var _loading = false;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: DriveSyncText.syncWithGoogleDrive,
      icon: Icons.cloud_sync_outlined,
      variant: AppButtonVariant.secondary,
      isLoading: _loading,
      onPressed: _sync,
    );
  }

  Future<void> _sync() async {
    if (_loading) {
      return;
    }
    setState(() => _loading = true);
    final authorization = ref.read(deckTransferAuthorizationProvider);
    final repository = ref.read(driveSyncRepositoryProvider);
    DeckTransferSession? session;
    try {
      session = await authorization.request(interactive: true);
      if (session == null) {
        _report(DriveSyncText.authRequired);
        return;
      }

      await repository.syncCatalog(session.accessToken);
      if (mounted) {
        widget.onSynced?.call();
        _report(DriveSyncText.catalogSynced);
      }
    } on DeckTransferAuthenticationRequired {
      if (session != null) {
        await authorization.invalidate(session.accessToken);
      }
      _report(DriveSyncText.authRequired);
    } catch (_) {
      _report(DriveSyncText.catalogUnavailable);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _report(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
