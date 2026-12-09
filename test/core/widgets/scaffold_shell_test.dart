import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/theme/app_colors.dart';
import 'package:memora/core/widgets/scaffold_shell.dart';

void main() {
  testWidgets('dark shell paints behind a transparent deck toolbar', (
    tester,
  ) async {
    final surface = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: RepaintBoundary(
          key: surface,
          child: ColoredBox(
            color: Colors.white,
            child: ScaffoldShell(
              isDark: true,
              appBar: AppBar(backgroundColor: Colors.transparent),
              body: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    final boundary =
        surface.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();

      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final pixel = bytes.getUint32((20 * image.width + 20) * 4);
      image.dispose();
      expect(pixel, (AppColors.background.toARGB32() << 8 & 0xffffffff) | 0xff);
    });
  });
}
