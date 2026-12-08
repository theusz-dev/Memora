#!/usr/bin/env bash
# Compila o Memora em modo release e instala no iPhone por cima da versão atual.
#
# Com a conta gratuita da Apple, o perfil de assinatura vence em 7 dias. Rode
# este script de novo antes disso. A instalação por cima mantém os decks, os
# cards e a chave de IA. Não apague o app do iPhone: apagar remove os dados.
#
# Uso: scripts/instalar-iphone.sh [UDID-ou-nome-do-iPhone]
# Opcional: crie dart_defines.local.json (fora do git) com
#   {"MEMORA_GOOGLE_IOS_CLIENT_ID": "..."} para ativar o Google Drive.
set -euo pipefail

cd "$(dirname "$0")/.."

device="${1:-${MEMORA_IPHONE:-}}"
if [[ -z "$device" ]]; then
  device="$(xcrun devicectl list devices --json-output /dev/stdout 2>/dev/null |
    python3 -c '
import json, sys
text = sys.stdin.read()
data = json.loads(text[text.index("{"):])
for d in data["result"]["devices"]:
    hw = d.get("hardwareProperties", {})
    if hw.get("reality") == "physical" and hw.get("deviceType") == "iPhone":
        print(hw["udid"]); break
')"
fi
if [[ -z "$device" ]]; then
  echo "Nenhum iPhone encontrado. Conecte por cabo ou deixe no mesmo Wi-Fi e desbloqueado." >&2
  exit 1
fi

defines=()
if [[ -f dart_defines.local.json ]]; then
  defines=(--dart-define-from-file=dart_defines.local.json)
fi

flutter build ios --release ${defines[@]+"${defines[@]}"}
xcrun devicectl device install app --device "$device" build/ios/iphoneos/Runner.app

echo
echo "Instalado. Próxima renovação até: $(date -v+6d '+%d/%m/%Y')"
