import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicing/app_theme.dart';

/// 配色无障碍回归测试（2026-12-05 黑白解构改版引入）。
///
/// 目的：把「可读性」从主观审美变成可自动校验的契约，任何后续改色只要
/// 把正文/提示文字压到 WCAG 2.2 AA 以下就会在这里失败，而不是等到用户
/// 在手机上眯眼才发现。
///
/// 阈值依据：
/// - 正文/提示文字（正常字号）：对背景 ≥ 4.5:1（WCAG 1.4.3 AA）；
/// - 非文本控件（图标、结构线、焦点）：对相邻色 ≥ 3:1（WCAG 1.4.11 AA）；
/// - 装饰性分割线不属于必需控件，只保证「可见」即可。
///
/// 覆盖的颜色对严格按 App 里真实出现的「前景色 / 实际背景色」组合来测，
/// 不做无意义的全排列，避免测试变成数值游戏。

/// WCAG 2.x 单通道线性化（输入为 0~1 的 sRGB 分量）。
double _linearize(double channel) {
  return channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

/// WCAG 2.x 相对亮度。
double relativeLuminance(Color color) =>
    0.2126 * _linearize(color.r) +
    0.7152 * _linearize(color.g) +
    0.0722 * _linearize(color.b);

/// WCAG 2.x 对比度（1:1 ~ 21:1）。
double contrastRatio(Color foreground, Color background) {
  final a = relativeLuminance(foreground);
  final b = relativeLuminance(background);
  final high = math.max(a, b);
  final low = math.min(a, b);
  return (high + 0.05) / (low + 0.05);
}

void main() {
  group('正文与提示文字对比度 ≥ 4.5:1', () {
    // 页面底色、一级表面、浮层表面、输入框填充——正文可能落在的四种背景。
    const textBackgrounds = <String, Color>{
      'background': AppColors.background,
      'surface': AppColors.surface,
      'surfaceRaised': AppColors.surfaceRaised,
      'inputFill': AppColors.inputFill,
    };

    for (final entry in textBackgrounds.entries) {
      final name = entry.key;
      final background = entry.value;

      test('textPrimary on $name', () {
        expect(
          contrastRatio(AppColors.textPrimary, background),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('textSecondary on $name', () {
        expect(
          contrastRatio(AppColors.textSecondary, background),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('textHint on $name', () {
        // 旧配色正是在这里失守：#6B6B6B 在旧 surface 上只有 2.10:1。
        expect(
          contrastRatio(AppColors.textHint, background),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });

  group('语义色作为文字时对比度 ≥ 4.5:1', () {
    for (final entry in <String, Color>{
      'background': AppColors.background,
      'surface': AppColors.surface,
    }.entries) {
      final name = entry.key;
      final background = entry.value;

      test('success on $name', () {
        expect(
          contrastRatio(AppColors.success, background),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('warning on $name', () {
        expect(
          contrastRatio(AppColors.warning, background),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('error on $name', () {
        expect(
          contrastRatio(AppColors.error, background),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });

  group('反白色块与按钮文字', () {
    test('onPrimary on primary（主按钮：白底黑字）', () {
      expect(
        contrastRatio(AppColors.onPrimary, AppColors.primary),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('onError on error（危险按钮：红底黑字）', () {
      expect(
        contrastRatio(AppColors.onError, AppColors.error),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('onErrorContainer on errorContainer（柔和错误提示）', () {
      expect(
        contrastRatio(AppColors.onErrorContainer, AppColors.errorContainer),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  group('非文本控件对比度 ≥ 3:1', () {
    test('cameraForeground on cameraControlScrim（相机画面上的关闭按钮）', () {
      // 遮罩是半透明黑，必须按「底层相机画面是全白」这一最坏情况合成：
      // 50% 黑叠纯白 ≈ 中灰，白图标叠在上面仍需 ≥3:1 才看得清。
      final worstCaseBackdrop = Color.alphaBlend(
        AppColors.cameraControlScrim,
        const Color(0xFFFFFFFF),
      );
      expect(
        contrastRatio(AppColors.cameraForeground, worstCaseBackdrop),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('error on surface（未连接状态点/文字）', () {
      expect(
        contrastRatio(AppColors.error, AppColors.surface),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('primary on inputFill（输入框焦点边框）', () {
      expect(
        contrastRatio(AppColors.primary, AppColors.inputFill),
        greaterThanOrEqualTo(3.0),
      );
    });
  });

  group('自动 Enter 开关行尾图标配色', () {
    test('开启=绿色对勾，关闭=红色叉号（不再使用灰白次级色）', () {
      expect(AppColors.autoEnterToggleIcon(true), AppColors.success);
      expect(AppColors.autoEnterToggleIcon(false), AppColors.error);
      expect(
        AppColors.autoEnterToggleIcon(false),
        isNot(AppColors.textSecondary),
      );
    });

    test('关闭态红色叉号在菜单浮层 surfaceRaised 上对比度 ≥ 3:1', () {
      expect(
        contrastRatio(
          AppColors.autoEnterToggleIcon(false),
          AppColors.surfaceRaised,
        ),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('开启态绿色对勾在菜单浮层 surfaceRaised 上对比度 ≥ 3:1', () {
      expect(
        contrastRatio(
          AppColors.autoEnterToggleIcon(true),
          AppColors.surfaceRaised,
        ),
        greaterThanOrEqualTo(3.0),
      );
    });
  });

  group('冷色玻璃表面', () {
    test('启动后所有常用中性色、选区和连接状态去除黄调', () {
      final theme = buildAppTheme();
      for (final color in [
        AppColors.background,
        AppColors.inputFill,
        AppColors.surface,
        AppColors.surfaceRaised,
        AppColors.textPrimary,
        AppColors.textSecondary,
        AppColors.textHint,
        AppColors.warning,
        AppColors.paused,
        theme.colorScheme.outline,
        theme.colorScheme.secondaryContainer,
        theme.colorScheme.primaryContainer,
        theme.colorScheme.tertiaryContainer,
        theme.textSelectionTheme.selectionColor!,
      ]) {
        expect(color.b, greaterThanOrEqualTo(color.r), reason: '$color');
        expect(color.b, greaterThanOrEqualTo(color.g), reason: '$color');
      }
    });

    test('高光区域依然能读清提示，暂停与连接中的颜色有别', () {
      final lit =
          Color.alphaBlend(const Color(0x18FFFFFF), AppColors.surfaceRaised);
      expect(contrastRatio(AppColors.textHint, lit), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(AppColors.paused, lit), greaterThanOrEqualTo(4.5));
      expect(AppColors.paused, isNot(AppColors.warning));
    });
    test('大面积背景不是纯黑', () {
      expect(AppColors.background, isNot(equals(const Color(0xFF000000))));
      // 相对亮度保持很低，才符合暗色主题；同时留一点底噪避免 OLED 纯黑光晕。
      expect(relativeLuminance(AppColors.background), lessThan(0.02));
    });

    test('正文不是纯白（只有语义信号才用纯白）', () {
      expect(AppColors.textPrimary, isNot(equals(const Color(0xFFFFFFFF))));
      expect(
        relativeLuminance(AppColors.textPrimary),
        greaterThan(0.7),
      );
    });

    test('纸面阶梯严格递增：background < inputFill < surface < surfaceRaised', () {
      expect(
        relativeLuminance(AppColors.background),
        lessThan(relativeLuminance(AppColors.inputFill)),
      );
      expect(
        relativeLuminance(AppColors.inputFill),
        lessThan(relativeLuminance(AppColors.surface)),
      );
      expect(
        relativeLuminance(AppColors.surface),
        lessThan(relativeLuminance(AppColors.surfaceRaised)),
      );
    });

    test('分割线可见但不喧宾夺主', () {
      // 分割线是低透明度白色叠层，必须先与表面合成再比较，否则会把
      // 半透明色误当成纯白算出 16:1 的假高对比。
      final dividerOnSurface =
          Color.alphaBlend(AppColors.divider, AppColors.surface);
      final ratio = contrastRatio(dividerOnSurface, AppColors.surface);
      expect(ratio, greaterThan(1.05));
      expect(ratio, lessThan(2.0));
    });
  });

  group('ThemeData 与调色板保持一致', () {
    final theme = buildAppTheme();
    final scheme = theme.colorScheme;

    test('ColorScheme 关键槽位绑定到 AppColors', () {
      expect(scheme.brightness, Brightness.dark);
      expect(scheme.primary, AppColors.primary);
      expect(scheme.onPrimary, AppColors.onPrimary);
      expect(scheme.surface, AppColors.surface);
      expect(scheme.onSurface, AppColors.textPrimary);
      expect(scheme.error, AppColors.error);
      expect(scheme.onError, AppColors.onError);
      expect(scheme.outline, AppColors.outline);
      // surfaceTint 必须透明：M3 默认会给表面叠加主色调，暗色下容易发脏。
      expect(scheme.surfaceTint, Colors.transparent);
    });

    test('页面背景与表面主题使用黑白解构 token', () {
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.cardColor, AppColors.surface);
      expect(theme.dialogTheme.backgroundColor, AppColors.surfaceRaised);
      expect(theme.iconTheme.color, AppColors.textPrimary);
    });

    test('光标与选区使用反白主色', () {
      expect(theme.textSelectionTheme.cursorColor, AppColors.primary);
      expect(theme.textSelectionTheme.selectionHandleColor, AppColors.primary);
    });

    test('SnackBar 使用反白纸条样式（纸白底 + 墨黑字）', () {
      expect(theme.snackBarTheme.backgroundColor, AppColors.textPrimary);
      expect(
        theme.snackBarTheme.contentTextStyle?.color,
        AppColors.background,
      );
    });

    test('输入框提示文字使用 textHint 而不是默认灰', () {
      expect(theme.inputDecorationTheme.hintStyle?.color, AppColors.textHint);
    });
  });
}
