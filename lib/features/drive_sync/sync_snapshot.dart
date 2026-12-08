import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../core/database/app_database.dart';
import '../backup/backup_data.dart';

/// Chave do arquivo de configurações entre os arquivos de uma instalação. Não
/// colide com decks, que usam UUID.
const String kSettingsSnapshotKey = 'settings';

/// Um deck com tudo o que pertence a ele, no formato do backup.
///
/// Reaproveitar o formato do backup é o que permite mesclar com as mesmas
/// regras do import. Não leva `exportedAt`: o arquivo só é reenviado quando o
/// conteúdo muda, e um horário mudaria a cada sincronização.
Map<String, Object?> deckSnapshot({
  required LocalDeck deck,
  required List<LocalCard> cards,
  required List<LocalReview> reviews,
  required List<LocalChatMessage> messages,
}) => {
  'app': kBackupApp,
  'kind': 'deck',
  'schema': AppDatabase.latestSchemaVersion,
  'decks': [deck.toJson()],
  'cards': cards.map((card) => card.toJson()).toList(),
  'reviews': reviews.map((review) => review.toJson()).toList(),
  'chatMessages': messages.map((message) => message.toJson()).toList(),
};

/// Uma configuração e quando ela mudou (epoch ms).
typedef SyncedSetting = ({String? value, int updatedAt});

Map<String, Object?> settingsSnapshot({
  required SyncedSetting apiKey,
  required SyncedSetting themeMode,
}) => {
  'app': kBackupApp,
  'kind': kSettingsSnapshotKey,
  'deepseekApiKey': {'value': apiKey.value, 'updatedAt': apiKey.updatedAt},
  'themeMode': {'value': themeMode.value, 'updatedAt': themeMode.updatedAt},
};

/// Lê uma configuração de um arquivo de configurações.
SyncedSetting? settingFromJson(Object? source) {
  if (source is! Map<String, dynamic>) {
    return null;
  }
  final value = source['value'];
  final updatedAt = source['updatedAt'];
  if ((value != null && value is! String) || updatedAt is! int) {
    return null;
  }
  return (value: value as String?, updatedAt: updatedAt);
}

typedef EncodedSnapshot = ({String key, String hash, Uint8List content});

/// Codifica os arquivos e comprime só os que mudaram desde [previousHashes].
///
/// Roda fora da thread da interface (`compute`): com um ano de estudo, gerar
/// tudo leva algumas centenas de milissegundos.
List<EncodedSnapshot> encodeChangedSnapshots(
  ({
    Map<String, Map<String, Object?>> snapshots,
    Map<String, String> previousHashes,
  })
  input,
) {
  final changed = <EncodedSnapshot>[];
  for (final MapEntry(:key, :value) in input.snapshots.entries) {
    final bytes = utf8.encode(jsonEncode(value));
    final hash = snapshotHash(bytes);
    if (input.previousHashes[key] != hash) {
      changed.add((
        key: key,
        hash: hash,
        content: GZipEncoder().encodeBytes(bytes),
      ));
    }
  }
  return changed;
}

/// Identifica o conteúdo de um arquivo para saber se ele mudou.
///
/// Dois checksums de 32 bits e o tamanho: funciona também na Web, onde não
/// há inteiros de 64 bits.
String snapshotHash(List<int> bytes) =>
    '${getCrc32(bytes).toRadixString(16)}'
    '-${getAdler32(bytes).toRadixString(16)}'
    '-${bytes.length}';

/// Descomprime e decodifica um arquivo, fora da thread da interface.
///
/// Qualquer falha vira [FormatException]: para quem sincroniza, gzip ou JSON
/// corrompido dá no mesmo.
Object? decodeSnapshot(List<int> content) {
  try {
    return jsonDecode(utf8.decode(GZipDecoder().decodeBytes(content)));
  } catch (_) {
    throw const FormatException('Invalid sync snapshot');
  }
}
