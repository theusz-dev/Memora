import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/contracts/deck_transfer_gateway.dart';
import '../../../core/backend/gateway_providers.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/app_button.dart';
import '../drive_sync_repository.dart';
import '../drive_sync_text.dart';

class DrivePublishButton extends ConsumerStatefulWidget {
  const DrivePublishButton({super.key, required this.deckId});

  final String deckId;

  @override
  ConsumerState<DrivePublishButton> createState() => _DrivePublishButtonState();
}

class _DrivePublishButtonState extends ConsumerState<DrivePublishButton> {
  var _publishing = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppDimensions.lg),
      child: Tooltip(
        message: DriveSyncText.publishHelp,
        child: AppButton(
          label: DriveSyncText.publish,
          icon: Icons.send_outlined,
          isLoading: _publishing,
          onPressed: _publish,
        ),
      ),
    );
  }

  Future<void> _publish() async {
    if (_publishing) {
      return;
    }
    setState(() => _publishing = true);
    final authorization = ref.read(deckTransferAuthorizationProvider);
    final repository = ref.read(driveSyncRepositoryProvider);
    final deckId = widget.deckId;
    DeckTransferSession? session;
    var message = DriveSyncText.unavailable;
    try {
      session = await authorization.request(interactive: true);
      if (session == null) {
        message = DriveSyncText.authRequired;
      } else {
        await repository.publish(deckId, session.accessToken);
        message = DriveSyncText.published;
      }
    } on DeckTransferAuthenticationRequired {
      if (session != null) {
        await authorization.invalidate(session.accessToken);
      }
      message = DriveSyncText.authRequired;
    } catch (_) {
      // A tentativa pode ser repetida usando os mesmos IDs.
    } finally {
      if (mounted) {
        setState(() => _publishing = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }
}
