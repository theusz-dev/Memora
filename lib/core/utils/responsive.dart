import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../constants/app_constants.dart';
import '../theme/app_dimensions.dart';

class Responsive {
  const Responsive._();

  static const double mobileBreakpoint = 600;
  static const double webDesktopBreakpoint = 840;
  static const double desktopBreakpoint = 1024;

  static const double webContentMaxWidth = 1160;
  static const double webReadingMaxWidth = 820;
  static const double webStudyMaxWidth = 760;
  static const double webSidebarWidth = 248;

  /// Permite simular o ambiente Web em testes de widget sem alterar o
  /// comportamento em produção (onde [kIsWeb] é a fonte da verdade).
  @visibleForTesting
  static bool? debugForceWeb;

  static bool get _isWeb => debugForceWeb ?? kIsWeb;

  static bool isMobile(BuildContext context) {
    return MediaQuery.sizeOf(context).width < mobileBreakpoint;
  }

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= mobileBreakpoint && width < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= desktopBreakpoint;
  }

  /// Verdadeiro somente na versão Web em telas largas (>= 840px).
  /// Garante que iOS, Android e Web mobile permaneçam 100% intocados.
  static bool isWebDesktop(BuildContext context) {
    return _isWeb && MediaQuery.sizeOf(context).width >= webDesktopBreakpoint;
  }

  static EdgeInsets contentPadding(BuildContext context) {
    if (isDesktop(context)) {
      return const EdgeInsets.all(AppDimensions.xxxl);
    }

    if (isTablet(context)) {
      return const EdgeInsets.all(AppDimensions.xxl);
    }

    return const EdgeInsets.all(AppDimensions.lg);
  }

  static EdgeInsets webPagePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 1280 ? AppDimensions.xxxl : AppDimensions.xxl;
    return EdgeInsets.symmetric(
      horizontal: horizontal,
      vertical: AppDimensions.xxl,
    );
  }

  static Widget constrainedContent({required Widget child}) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppConstants.kContentMaxWidth,
        ),
        child: child,
      ),
    );
  }

  static Widget constrainedWebContent({
    required Widget child,
    double maxWidth = webContentMaxWidth,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }

  /// No Web desktop usa largura confortável de leitura; no mobile mantém
  /// exatamente [constrainedContent].
  static Widget adaptiveReadingContent({
    required BuildContext context,
    required Widget child,
    double webMaxWidth = webReadingMaxWidth,
  }) {
    if (isWebDesktop(context)) {
      return constrainedWebContent(maxWidth: webMaxWidth, child: child);
    }
    return constrainedContent(child: child);
  }
}
