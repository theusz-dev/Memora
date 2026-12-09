import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_themes.dart';

/// Aplica a paleta do `Theme` atual em [AppColors].
///
/// Fica no `builder` do `MaterialApp`. Como os getters de [AppColors] não
/// avisam ninguém quando mudam, a troca de tema reconstrói toda a árvore
/// abaixo daqui, mantendo o estado das telas.
class ActivePaletteScope extends StatelessWidget {
  const ActivePaletteScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<AppPalette>() ?? AppThemes.defaultDark;
    if (!identical(palette, AppColors.palette)) {
      AppColors.palette = palette;
      (context as Element).visitChildren(_rebuild);
    }
    return child;
  }

  static void _rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_rebuild);
  }
}
