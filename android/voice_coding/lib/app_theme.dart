import 'package:flutter/material.dart';

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double componentPadding = 14;
  static const double componentGap = 12;
  static const double borderRadius = 12;
}

/// 冷色暗底与银白文字贯穿启动页、输入区、弹层和选择手柄。状态点用
/// 颜色外加文字或图形表达，避免连接中、暂停和失败都被看成一种状态。
class AppColors {
  static const Color background = Color(0xFF090D14);
  static const Color inputFill = Color(0xFF10151E);
  static const Color surface = Color(0xFF171D27);
  static const Color surfaceRaised = Color(0xFF222B39);
  static const Color textPrimary = Color(0xFFF1F5FC);
  static const Color textSecondary = Color(0xFFCFD8E7);
  static const Color textHint = Color(0xFFAEBBD0);
  static const Color primary = textPrimary;
  static const Color onPrimary = background;
  static const Color success = Color(0xFF65E5B3);
  static const Color warning = Color(0xFF99CAFF);
  static const Color paused = Color(0xFFC1B5FF);
  static const Color error = Color(0xFFFF879D);
  static const Color onError = background;
  static const Color errorContainer = Color(0xFF401A2B);
  static const Color onErrorContainer = Color(0xFFFFD9E3);
  static const Color divider = Color(0x20DDEBFF);
  static const Color border = Color(0x38DDEBFF);
  static const Color outline = Color(0xFF8190A8);
  static const Color pressSplash = Color(0x24C7E1FF);
  static const Color pressHighlight = Color(0x14DDEBFF);
  static const Color selectedTint = Color(0x1F79B6FF);
  static const Color scrim = Color(0xA0050911);
  static const Color shadow = Color(0x52000612);
  static const Color cameraSuccessScrim = Color(0x29000000);
  static const Color cameraControlScrim = Color(0xA3090D14);
  static const Color cameraHaloScrim = Color(0x99000000);
  static const Color cameraForeground = Color(0xFFFFFFFF);

  // 保留原有绿勾 / 红叉开关约定，避免把「关闭」误认为按钮不可用。
  static Color autoEnterToggleIcon(bool isEnabled) =>
      isEnabled ? success : error;
}

class AppTextStyles {
  static const TextStyle label = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const TextStyle body = TextStyle(
    fontSize: 16,
    color: AppColors.textPrimary,
  );
  static const TextStyle hint = TextStyle(
    fontSize: 13,
    color: AppColors.textHint,
  );
}

/// 显式指定 Material 各级表面，阻止系统种子色或默认色调覆盖弹层。
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    // 主色：反白（白底黑字）
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: Color(0xFF293847),
    onPrimaryContainer: AppColors.textPrimary,
    // 次色：灰白，用于次要控件
    secondary: AppColors.textSecondary,
    onSecondary: AppColors.onPrimary,
    secondaryContainer: Color(0xFF202937),
    onSecondaryContainer: AppColors.textPrimary,
    // 第三色：中灰
    tertiary: AppColors.textHint,
    onTertiary: AppColors.onPrimary,
    tertiaryContainer: Color(0xFF1B2432),
    onTertiaryContainer: AppColors.textPrimary,
    // 语义
    error: AppColors.error,
    onError: AppColors.onError,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    // 表面阶梯
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    surfaceDim: AppColors.background,
    surfaceBright: AppColors.surfaceRaised,
    surfaceContainerLowest: Color(0xFF06090F),
    surfaceContainerLow: AppColors.inputFill,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: Color(0xFF202937),
    surfaceContainerHighest: AppColors.surfaceRaised,
    onSurfaceVariant: AppColors.textSecondary,
    // 线条与遮罩
    outline: AppColors.outline,
    outlineVariant: Color(0xFF3F5067),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    // 反相（SnackBar 等）
    inverseSurface: AppColors.textPrimary,
    onInverseSurface: AppColors.background,
    inversePrimary: Color(0xFF425775),
    surfaceTint: Colors.transparent,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    cardColor: AppColors.surface,
    // 统一图标颜色，避免 Icon 默认取 onSurfaceVariant 时在深色下偏灰。
    iconTheme: const IconThemeData(color: AppColors.textPrimary),
    primaryIconTheme: const IconThemeData(color: AppColors.textPrimary),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.primary,
      selectionColor: Color(0x558CBFFF),
      selectionHandleColor: AppColors.primary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.inputFill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
        borderSide: const BorderSide(color: AppColors.textHint),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
        borderSide: const BorderSide(color: AppColors.primary, width: 1),
      ),
      hintStyle: const TextStyle(color: AppColors.textHint),
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      floatingLabelStyle: const TextStyle(color: AppColors.primary),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: AppColors.textPrimary, fontSize: 16),
      bodyMedium: TextStyle(color: AppColors.textPrimary, fontSize: 14),
      bodySmall: TextStyle(color: AppColors.textSecondary, fontSize: 12),
      titleLarge: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      titleMedium: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      labelLarge: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: const CardThemeData(color: AppColors.surface),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      backgroundColor: AppColors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      // 弹窗标题和正文走与主界面相同的 Android 字体与系统中文回退。
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        color: AppColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: TextStyle(
        fontFamily: 'Roboto',
        color: AppColors.textSecondary,
        fontSize: 16,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 1,
    ),
    // 反白主按钮与菜单使用相同的银白色。
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: const Color(0xFF202937),
        disabledForegroundColor: AppColors.textHint,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    // 浮动反馈不覆盖底部状态提示。
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: TextStyle(
        fontFamily: 'Roboto',
        color: AppColors.background,
        fontSize: 14,
      ),
    ),
  );
}
