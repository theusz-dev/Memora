# Temas do Memora

Cada tema é uma **paleta**: um arquivo em `palettes/` com todas as cores do app.
O registro `app_themes.dart` diz quais paletas existem, em que ordem aparecem
no seletor de aparência e quais são as padrão. Nenhuma tela define cor própria.

| Arquivo | Papel |
|---|---|
| `app_palette.dart` | Classe `AppPalette`: os tokens que todo tema precisa preencher |
| `palettes/*_palette.dart` | Um tema por arquivo (hoje: `tinta`, `lamparina`, `salvia`, `lousa`, `obsidiana`, `papel`, `nevoa`, `sumi`, `original` e `original-claro`) |
| `app_themes.dart` | Registro: `all`, `defaultLight`, `defaultDark`, `legacyLight`, `legacyDark`, `defaultPreference` |
| `app_colors.dart` | O que as telas usam (`AppColors.primary`…): devolve a cor do tema ativo |
| `app_theme.dart` | Monta o `ThemeData` do Material a partir de uma paleta |
| `active_palette_scope.dart` | No `builder` do `MaterialApp`: aplica a paleta e reconstrói a árvore na troca |
| `theme_preference_controller.dart` | Guarda a escolha (`id` do tema ou `system`) em `shared_preferences` |

O seletor (`features/profile/widgets/appearance_tile.dart`) lista os temas
direto de `AppThemes.all`, mais a opção **Automático**, que usa `defaultLight`
quando o aparelho está no modo claro e `defaultDark` quando está no escuro. A
escolha é sincronizada pelo Drive (`SyncRepository`) e aceita qualquer id de
`AppThemes.all`.

As preferências antigas `light` e `dark`, de antes dos temas nomeados, abrem
`legacyLight` e `legacyDark` (o visual Original). Assim quem já usava o app
continua com o mesmo tema.

## Adicionar um tema

1. Crie `palettes/<nome>_palette.dart` copiando um tema existente com o mesmo
   brilho (claro ou escuro) e troque as cores. Preencha todos os campos de
   `AppPalette` (o significado de cada um está documentado na classe):
   - `id`: minúsculo, sem espaço, **único e permanente**. Ele fica salvo nas
     preferências e no Drive. Nunca reutilize o id de um tema removido. Não use
     `system`, `light` nem `dark`.
   - `name` e `description`: o que aparece no seletor.
   - `brightness`: `Brightness.light` ou `Brightness.dark`.
   - `onPrimary` precisa ter bom contraste sobre `primary` (texto dos botões).
   - `glow` e `highlight` são opcionais. Deixe sem valor (transparente) para um
     visual chapado, sem brilho neon.
2. Registre em `app_themes.dart`: importe o arquivo e inclua a constante em
   `all`, na posição em que o tema deve aparecer no seletor.
3. Opcional: para virar o padrão do modo Automático, aponte `defaultLight` ou
   `defaultDark` para ele.
4. Rode `flutter analyze` e `flutter test`. O teste
   `test/core/theme/app_themes_test.dart` verifica ids únicos, os padrões
   registrados e a troca de cores.

Não é preciso mexer em telas, textos nem na sincronização.

## Remover um tema

1. Tire a constante de `AppThemes.all` em `app_themes.dart` e apague o
   arquivo em `palettes/`.
2. Se ele era `defaultLight`, `defaultDark`, `legacyLight` ou `legacyDark`,
   aponte para outro tema com o mesmo brilho (o teste falha se algum deles não
   estiver em `all`).
3. Rode `flutter analyze` e `flutter test`.

Quem estava usando o tema removido cai no modo Automático sozinho: um id
desconhecido em `AppThemes.fixedPalette` vira `null`, ou seja, automático. Não
precisa de migração. O mesmo vale para um tema criado numa versão mais nova e
recebido pelo Drive.

## Regras para telas e widgets

- Cor sempre por `AppColors.<token>`. Nunca `Color(0x…)`, `Colors.white` ou
  `Colors.black` numa tela. Texto e ícone sobre um botão `primary` usam
  `AppColors.onPrimary`.
- Os getters de `AppColors` não são `const`. Um widget que usa cor não pode
  ser `const`.
- Brilho e sombra colorida: use `AppColors.glowAlpha(opacidade)`, nunca
  `AppColors.glow.withValues(...)`. Opacidade aplicada direto no transparente
  vira sombra preta.
- `isDark` (`Theme.of(context).brightness`) serve para ajustar opacidade e
  intensidade, não para escolher entre duas cores fixas. A paleta já é a do
  tema ativo.
- Se faltar um token, adicione o campo em `AppPalette`, preencha em **todas**
  as paletas e exponha em `AppColors`.
