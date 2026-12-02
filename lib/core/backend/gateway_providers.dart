import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../ai/deepseek_key_store.dart';
import '../database/app_database.dart';
import 'contracts/ai_gateway.dart';
import 'contracts/deck_transfer_gateway.dart';
import 'contracts/pdf_text_gateway.dart';
import 'local/deepseek_ai_gateway.dart';
import 'local/drive/drive_authorization_native.dart'
    if (dart.library.js_interop) 'local/drive/drive_authorization_web.dart'
    as drive;
import 'local/drive/google_drive_deck_gateway.dart';
import 'local/local_pdf_text_gateway.dart';

/// Ponto único onde o app escolhe a implementação de cada serviço externo.
final aiGatewayProvider = Provider<AiGateway>((ref) {
  final gateway = DeepSeekAiGateway(
    database: ref.watch(appDatabaseProvider),
    // Lida a cada chamada, e não capturada agora: assim trocar a chave na tela
    // de configuração vale na operação seguinte, sem recriar o gateway.
    readApiKey: () => ref.read(deepSeekKeyProvider),
  );
  ref.onDispose(gateway.close);
  return gateway;
});

/// Extração de texto de PDF, no próprio aparelho.
final pdfTextGatewayProvider = Provider<PdfTextGateway>((ref) {
  return const LocalPdfTextGateway();
});

final deckTransferConfiguredProvider = Provider<bool>((ref) {
  return drive.driveAuthorizationConfigured;
});

final deckTransferAuthorizationProvider = Provider<DeckTransferAuthorization>((
  ref,
) {
  return drive.createDriveAuthorization();
});

final deckTransferGatewayProvider = Provider<DeckTransferGateway>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return GoogleDriveDeckGateway(client);
});
