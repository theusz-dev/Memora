#!/usr/bin/env bash
# Gera o Memora Web em build/web, pronto para publicar no Cloudflare.
#
# Publicação: automática pelo job deploy-web do CI em push na main.
# Manual, se precisar: painel do Cloudflare → Workers & Pages → memora-web →
# novo deploy → enviar a PASTA build/web inteira (ou um .zip dela). Não envie
# os arquivos soltos: o Cloudflare usa o conteúdo da pasta como raiz do site.
# Endereço: https://memora-web.matheustae.workers.dev
#
# O client ID OAuth da Web não é segredo (vai no JavaScript publicado). Ele só
# funciona nas origens autorizadas no Google Cloud; o endereço acima precisa
# estar lá.
#
# Uso: scripts/gerar-web.sh
set -euo pipefail

cd "$(dirname "$0")/.."

web_client_id='951584128337-ja60f9uq20obmp0asoj2ogjjha4lkp8i.apps.googleusercontent.com'

flutter build web --release --dart-define=MEMORA_GOOGLE_WEB_CLIENT_ID="$web_client_id"

echo
echo "Pronto: $(pwd)/build/web"
echo "Envie essa pasta no Cloudflare e recarregue o site com Cmd+Shift+R."
