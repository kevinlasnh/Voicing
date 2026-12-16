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

/// 黑白解构（Black & White Deconstructivism）配色系统。
///
/// 2026-12-05 改版：把原来的「暖棕底 + 暖橙强调色」换成黑白解构风格。
/// 本文件只负责颜色，不包含任何间距、圆角、字号、布局逻辑，保证
/// 「只换配色、不动构图与 UI 元素」。
///
/// 设计原则：
/// 1. 纸墨分层：背景 / 输入框 / 卡片 / 浮层是四级「近黑纸面」明度阶梯，
///    层级靠明度差与结构线表达，而不是靠彩色；
/// 2. 反差即结构：正文用纸白、次级用灰白、提示用中灰，形成印刷品的
///    三级文字层次，摒弃原来的低对比暖灰（提示文字在旧配色里仅 2.1:1）；
/// 3. 单一信号色：信号红只用于「异常 / 危险」和用户明确指定的
///    「自动 Enter」关闭态叉号，正常状态用绿色 / 纸白、中间状态用低饱和
///    琥珀，避免多色并置破坏黑白基调；
/// 4. 长时间舒适：大面积背景不用纯黑 #000000（避免 OLED 纯黑与浅色文字
///    之间的光晕 halation 与过高亮度对比带来的疲劳），纯白 #FFFFFF 也只
///    用于相机画面等极少量必须纯白的强调（二维码角标、相机控件）。
///
/// 无障碍：正文/提示文字对实际背景的对比度均 ≥ 4.5:1，非文本结构线
/// ≥ 3:1，由 `test/theme_contrast_test.dart` 自动校验，防止后续改色回退。
class AppColors {
  // ---------------------------------------------------------------------
  // 纸面阶梯（由暗到亮）：背景 → 输入框 → 卡片/菜单 → 浮层/对话框
  // ---------------------------------------------------------------------
  /// 页面底色：近黑、微暖的中性墨色，不用纯黑。
  static const Color background = Color(0xFF080807);

  /// 对话框输入框、扫码错误页等「凹陷」表面的填充色。
  static const Color inputFill = Color(0xFF121211);

  /// 一级表面：顶部状态格、输入区等常驻卡片。
  static const Color surface = Color(0xFF212120);

  /// 二级表面：菜单面板、对话框等浮层，比卡片再亮一档，
  /// 保证暗色下浮层与背景拉开可辨识的明度差（约 1.4:1 + 阴影）。
  static const Color surfaceRaised = Color(0xFF333331);

  // ---------------------------------------------------------------------
  // 文字阶梯：主文字（纸白）→ 次级（灰白）→ 提示（中灰）
  // ---------------------------------------------------------------------
  /// 主文字：带一点暖调的纸白，不是纯白，长时间阅读更柔和。
  static const Color textPrimary = Color(0xFFEDEAE3);

  /// 次级文字：对话框正文、说明性文案。
  static const Color textSecondary = Color(0xFFB8B7B1);

  /// 提示文字：输入框 hint、底部说明、空态文字。
  /// 旧配色 #6B6B6B 在旧 surface 上只有 2.10:1，几乎看不清，本次一并修正。
  static const Color textHint = Color(0xFF9D9D97);

  // ---------------------------------------------------------------------
  // 反白主色：黑白解构的核心——主操作是「白底黑字」的反白色块
  // ---------------------------------------------------------------------
  static const Color primary = Color(0xFFEDEAE3);
  static const Color onPrimary = Color(0xFF0B0B0A);

  // ---------------------------------------------------------------------
  // 语义色（面积都很小，不破坏黑白基调）
  // ---------------------------------------------------------------------
  /// 正常状态（已连接状态灯 / 开关开启的对勾 / 选中对勾 / 扫码成功角线）：
  /// 恢复为之前的绿色。注意：状态**文字**不再跟着变色，统一用纸白
  /// textPrimary，颜色只由状态灯承载，避免整行文字都染成红/黄/绿。
  static const Color success = Color(0xFF5CB87A);

  /// 中间状态（连接中 / 已连接但同步关闭）：低饱和琥珀，只用于文字与状态点。
  static const Color warning = Color(0xFFD6A24A);

  /// 异常 / 危险（未连接 / 扫码失败 / 删除确认）与「自动 Enter」关闭态叉号：
  /// 唯一的信号红。
  static const Color error = Color(0xFFFF7060);

  /// 「自动 Enter」菜单项行尾图标颜色：开启=绿色对勾，关闭=红色叉号。
  ///
  /// 2026-12-16：用户反馈关闭态叉号在 v2.10.5 黑白化后变成灰白
  /// `textSecondary`，要求改回红色；开启态绿色对勾保持不变。映射收敛在
  /// 这里，供 `main.dart` 的 `_buildToggleIcon` 与配色回归测试共用，避免
  /// 后续改色时只改一处、颜色再次跑偏。
  static Color autoEnterToggleIcon(bool isEnabled) =>
      isEnabled ? success : error;

  /// 信号红上的文字：深黑，保证红底黑字仍高对比（6.6:1）。
  static const Color onError = Color(0xFF0B0B0A);

  /// 错误态的容器底色（对话框危险按钮以外的极端情况备用）。
  static const Color errorContainer = Color(0xFF3A1310);

  /// 错误态容器上的文字（用于需要柔和提示的场景）。
  static const Color onErrorContainer = Color(0xFFFFD9D4);

  // ---------------------------------------------------------------------
  // 结构线与交互叠层
  // ---------------------------------------------------------------------
  /// 分割线：比边框更淡，形成「结构线 / 印刷分割」两级层次。
  static const Color divider = Color(0x1AFFFFFF);

  /// 结构边框（未使用于现有构图，仅作为 token 备用，避免后续硬编码白色）。
  static const Color border = Color(0x24FFFFFF);

  /// InkWell 按压水波纹：白色 10%，模拟印刷叠印。
  static const Color pressSplash = Color(0x1AFFFFFF);

  /// InkWell 按压高亮：白色 5%。
  static const Color pressHighlight = Color(0x0DFFFFFF);

  /// 当前选中行的常驻高亮底色：白色 5%，与 pressHighlight 同强度，
  /// 保证「选中行按压」与「普通行按压」的视觉亮度一致。
  static const Color selectedTint = Color(0x0DFFFFFF);

  // ---------------------------------------------------------------------
  // 浮层与遮罩
  // ---------------------------------------------------------------------
  /// 菜单/扫描页背后的遮罩：黑色 70%。
  static const Color scrim = Color(0xB8080807);

  /// 面板阴影：暗色主题下阴影很弱，主要靠表面明度差表达层级。
  static const Color shadow = Color(0x99000000);

  /// 扫码成功时的轻遮罩（黑色 16%）。
  static const Color cameraSuccessScrim = Color(0x29000000);

  /// 扫码页浮在相机画面上的控件底色（黑色 50%），必须在任何画面上都可读。
  static const Color cameraControlScrim = Color(0x80000000);

  /// 二维码角线的黑色衬底（60% 黑）：相机画面亮度不可控，白色角线必须先
  /// 垫一层黑描边，才能在浅色画面上依然可见。
  static const Color cameraHaloScrim = Color(0x99000000);

  /// 相机画面上的控制图标与二维码角标：这里必须用纯白，
  /// 因为背景是实时相机画面，纸白在浅色画面上会发灰。
  static const Color cameraForeground = Color(0xFFFFFFFF);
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

/// 构建全局主题。
///
/// 注意：这里显式填充了 ColorScheme 的全部关键槽位，而不是只填 primary。
/// 旧版本只覆盖了 primary/surface/error，其余槽位会落回 Material 默认的
/// 紫色系中性色（对话框、按钮禁用态、SnackBar 等会隐约发紫/发蓝），
/// 这也是旧界面「配色不统一」的隐藏来源之一。
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    // 主色：反白（白底黑字）
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: Color(0xFF2E2E2C),
    onPrimaryContainer: AppColors.textPrimary,
    // 次色：灰白，用于次要控件
    secondary: AppColors.textSecondary,
    onSecondary: AppColors.onPrimary,
    secondaryContainer: Color(0xFF2A2A28),
    onSecondaryContainer: AppColors.textPrimary,
    // 第三色：中灰
    tertiary: AppColors.textHint,
    onTertiary: AppColors.onPrimary,
    tertiaryContainer: Color(0xFF252523),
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
    surfaceContainerLowest: Color(0xFF050504),
    surfaceContainerLow: AppColors.inputFill,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: Color(0xFF2A2A28),
    surfaceContainerHighest: AppColors.surfaceRaised,
    onSurfaceVariant: AppColors.textSecondary,
    // 线条与遮罩
    outline: Color(0xFF5A5A57),
    outlineVariant: Color(0xFF3A3A38),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    // 反相（SnackBar 等）
    inverseSurface: AppColors.textPrimary,
    onInverseSurface: AppColors.background,
    inversePrimary: Color(0xFF5A5A56),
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
      selectionColor: Color(0x33F2F1EC),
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
        // 2026-12-05 配色修复：原来的 #3A3A38 边框叠在对话框表面上只有
        // 1.17:1，输入框未聚焦时几乎看不到边界；改用 textHint 后达 4.9:1。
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
      backgroundColor: AppColors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: TextStyle(
        color: AppColors.textSecondary,
        fontSize: 16,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 1,
    ),
    // 主按钮 = 反白色块（白底黑字），是黑白解构风格里唯一的「实心块」。
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: const Color(0xFF2A2A28),
        disabledForegroundColor: AppColors.textHint,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    // SnackBar 走反白：纸白底 + 墨黑字，像贴上去的一张小纸条。
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: TextStyle(
        color: AppColors.background,
        fontSize: 14,
      ),
    ),
  );
}
