# AGENTS.md — Memora

Você é um desenvolvedor Flutter sênior. **Memora** é uma plataforma de aprendizado com IA: decks de flashcards, geração via texto/PDF, estudo com autoavaliação, insights por card e chat com agente configurável por deck.

**Plataformas:** Web, Android, iOS | **Backend próprio:** nenhum | **IA:** DeepSeek-chat com chave do usuário. Offline-first no estudo. **Não avance de etapa sem confirmação explícita.**

Referência visual em `memora_view_design/` — manter direção UX/design system, sem copiar literalmente.

## Stack

Flutter, go_router, flutter_riverpod, Inter (assets), flutter_tts, file_picker, pdfx, shimmer, drift, drift_flutter, shared_preferences, connectivity_plus, http, syncfusion_flutter_pdf, url_launcher. Dev: drift_dev, build_runner.

**Integrações externas** são a DeepSeek e o Google Drive opcional. O Drive sincroniza tudo entre os aparelhos da mesma conta Google (celular, Web, tablet). O app usa a conta Google só para autorizar o Drive. `test/architecture/backend_boundary_test.dart` protege essa fronteira.

## Estrutura

- `lib/core/` — constants, backend (contratos + `local/`), identity, theme, utils, widgets, database
- `lib/features/` — onboarding, profile, decks, cards, generate, agent, study, backup, drive_sync

## Regras invioláveis

1. Valores visuais → `AppColors` / `AppTypography` / `AppDimensions`; strings → `RouteConstants` + classes `*_text` da feature
2. Telas com dados remotos: loading → error → data
3. Responsivo: `maxWidth: kContentMaxWidth` (≥640px); `Responsive.isMobile/isTablet/isDesktop`
4. Inputs `fontSize: 16`; touch targets ≥48px; widgets >100 linhas → `widgets/` da feature
5. **Local-first:** Drift é a fonte da verdade. Geração, chat, insight e sincronização pelo Drive precisam de rede e informam o estado separadamente. Não bloquear estudo offline
6. **Drift:** nunca editar `.g.dart` à mão. Após mudar tabelas:
   1. incrementar `AppDatabase.latestSchemaVersion`
   2. passo em `migration.onUpgrade` com `from` **e** `to`
   3. `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/`
   4. `dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/drift/generated/`
   5. `dart run build_runner build --delete-conflicting-outputs`
7. **Backend desacoplado:** features usam contratos em `core/backend/contracts/`; só `gateway_providers.dart` escolhe a implementação. Fluxo: `UI → Repository → Contract → Gateway → API`
8. O estudo funciona sem rede. Com o Drive conectado, cada instalação guarda na pasta privada do app (`appDataFolder`) um arquivo por deck (deck, cards, revisões, conversas, tombstones) e um de configurações (chave da DeepSeek e tema), e lê os dos outros aparelhos. Nada vai para servidor próprio. Sem telemetria ou analytics. Sem API key no código — só em `shared_preferences` via usuário

Constantes, tema e schema: ver `app_constants.dart`, `core/theme/` e `core/database/tables/`.

**Temas:** cada tema é uma paleta em `core/theme/palettes/`, registrada em `AppThemes.all` (hoje Tinta, Lousa & Giz, Obsidiana Azul, Névoa e Original). Telas usam só `AppColors.<token>`. Para adicionar ou remover um tema, siga `lib/core/theme/README.md`.

## Dados

| Dado | Onde |
|---|---|
| Decks, cards, reviews, chat | Drift (`deletedAt` = soft-delete real; reviews append-only) |
| Identidade, chave IA, onboarding | `shared_preferences` (chave e tema guardam quando mudaram, para a sincronização) |
| Backup manual | JSON via `BackupRepository` (import soma; conflito: `updatedAt` mais recente, empate pelo `createdAt` mais antigo; respeita tombstones) |
| Sincronização | `SyncRepository`: arquivos gzip `memora-sync-v1_<instalação>_<deck\|settings>.json` no Drive; baixa os dos outros aparelhos, mescla com as regras do backup e envia só o que mudou |

`userId` em decks isola backups de instalações diferentes. DAOs: `Stream<>` para listas, `Future<>` para pontuais.

## IA

Prompts em `lib/core/ai/deepseek_prompts.dart`. Sempre `max_tokens` + teto de entrada. Chat: `boundedChatHistory`. Gateway = 1 lote; `GenerateRepository` fatia em `kMaxCardsPerBatch` com `avoidFronts`. PDF no isolate (`LocalPdfTextGateway`); erros específicos; nunca rejeitar por texto demais (truncar). Insight gerado 1× e salvo em `cards.insight`. Timeouts: 90s geração / 45s chat+insight; 1 retry só para rede/5xx/ilegível.

## Rotas e portão

`/onboarding`, `/home`, `/settings/api-key`, `/settings/backup`, `/deck/:deckId` (+ `/study`, `/generate`, `/import`, `/cards/review`, `/chat`, `/agent-config`). Onboarding é o único portão (`kOnboardingKey`). A autorização do Drive é opcional.

**Sincronização:** `DriveSyncLifecycle` sincroniza ao abrir, ao voltar ao app, ao reconectar e 10 s após qualquer escrita no Drift. Na Web o token não renova sozinho: depois de recarregar, o painel pede reconexão.

## Publicação

| Onde | Como |
|---|---|
| Web — https://memora-web.matheustae.workers.dev | Automático: o job `deploy-web` do `ci.yml` roda depois dos testes, em push na `main` que mude `lib/`, `web/`, `assets/`, `pubspec.*` ou `wrangler.jsonc` (ou à mão pela aba Actions). Ele gera `build/web` com `scripts/gerar-web.sh` e publica com `wrangler deploy` (`wrangler.jsonc`; segredos `CLOUDFLARE_API_TOKEN` e `CLOUDFLARE_ACCOUNT_ID` no GitHub). Alternativa manual: enviar **a pasta** `build/web` em Workers & Pages → `memora-web`. Rotas usam `#/`, sem configuração de servidor. A origem precisa estar autorizada no client OAuth da Web no Google Cloud |
| iPhone (conta Apple gratuita) | `scripts/instalar-iphone.sh` instala por cima e mantém os dados; renovar a cada 7 dias; nunca apagar o app. Client ID iOS em `dart_defines.local.json` e esquema de URL em `ios/Flutter/GoogleDrive.xcconfig` (ambos fora do git) |
| Páginas legais | GitHub Pages a partir de `docs/` na `main` (ver `docs/_config.yml`) |

## Features (essencial)

- **Onboarding:** 4 páginas; chave DeepSeek opcional
- **Perfil:** aba `ProfileTab` na home (não é rota)
- **Decks:** Stream Drift; grid 2 colunas ≥600px
- **Geração/Chat:** exigem conexão; cards só após revisão
- **Estudo:** offline-first; embaralha offline / `due_date` online; flip 350ms; TTS; insight inline (botão desabilitado offline se ainda não gerado)
- **Agente:** templates em `agent_templates.dart`
- Offline: `ConnectivityService` + `OfflineBanner`; desabilitar ações que precisam de rede

## Avaliação (FSRS-6)

- Motor: pacote `fsrs` (`StudyScheduler` em `lib/features/study/study_scheduler.dart`), retenção alvo de 90%, `learningSteps` e `relearningSteps` vazios, `enableFuzzing: true` (preview nos botões usa cálculo sem fuzzing).
- Dias decorridos são calculados por **dia de calendário local** (evita truncar 21h → 09h como 0 dias); `dueDate` é salvo no início do dia local.
- **Retry na sessão:** apenas `Não sei` (`Again`) recoloca o card 3–10 posições à frente como reforço local, sem re-executar FSRS nem duplicar `reviews`.
- **Limite diário de novos:** `kNewCardsPerSession` (20) desconta cards novos cuja primeira revisão agendada ocorreu hoje.
- **Estudo livre (`freeStudy`):** grava `reviewKind = freePractice` (mantém streak, não altera FSRS nem acurácia).
- Persistir card + review na **mesma transação** via `CardRepository.updateScheduledProgress`.

## Não fazer

Hardcodar visual/string; tema fora de `core/theme/`; `BuildContext` fora da árvore; SDK de backend nas telas; providers globais para estado local; avançar sem checkpoint; bloquear estudo sem rede.

## Como trabalhar

1. **Think before coding** — explicitar premissas; se ambíguo, perguntar; se houver caminho mais simples, dizer
2. **Simplicity first** — só o pedido; sem abstração especulativa; menos código
3. **Surgical changes** — tocar só o necessário; limpar só o que você orphanou; bater o estilo existente
4. **Goal-driven** — critérios verificáveis; plano curto com checks; loop até passar
