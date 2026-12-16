import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 菜单气泡单元格之间的纵向间距（2026-12-16 独立气泡改造）。
///
/// 取值 = [AppSpacing.sm]（8dp），与「更多功能操作」按钮下沿到「刷新连接」
/// 单元格上沿的既有间距一致。右侧更多功能菜单的 5 个选项之间、左侧设备
/// 选择菜单的每个设备之间都使用同一个间距，视觉上形成均匀、独立的单元格。
const double menuCellGap = AppSpacing.sm;

/// 更多功能菜单与设备选择菜单共用的独立气泡单元格。
///
/// 2026-12-16：此前两个菜单都是「一整块圆角面板 + 行间 1px 分割线」，
/// 现在每个选项/设备各自是一个独立气泡：surfaceRaised 底色、12dp 圆角，
/// 由 [MenuCellColumn] 按 [menuCellGap] 分隔。气泡不再单独加阴影：
/// 外层 SingleChildScrollView 会硬切外圈阴影，且遮罩下阴影几乎不可见，
/// 层次已由浮层底色 + 圆角 + 8dp 间距表达。点击水波纹、长按、常驻选中
/// 高亮等交互语义保持与旧面板一致。
class MenuCell extends StatelessWidget {
  const MenuCell({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.backgroundColor = AppColors.surfaceRaised,
    this.overlayColor,
    this.highlightColor = AppColors.pressHighlight,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// 气泡底色；默认 surfaceRaised，与旧菜单面板（AppColors.surfaceRaised）一致。
  final Color backgroundColor;

  /// 叠加在底色上的状态色（如设备选中行传 AppColors.selectedTint）；
  /// null 表示不叠加，直接在底色上绘制水波纹。
  final Color? overlayColor;

  /// InkWell 按压高亮色；选中设备行传透明，避免与常驻高亮叠加变亮。
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(AppSpacing.borderRadius);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: borderRadius,
      ),
      child: Material(
        color: overlayColor ?? Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          splashColor: AppColors.pressSplash,
          highlightColor: highlightColor,
          customBorder: RoundedRectangleBorder(borderRadius: borderRadius),
          child: child,
        ),
      ),
    );
  }
}

/// 把一组菜单单元格纵向排列，并在相邻单元格之间插入 [menuCellGap]。
///
/// 右侧更多功能菜单、左侧设备选择菜单（含空态）都通过本组件布局，
/// 保证两套菜单的单元格风格与间距完全一致；组件会吸收落在气泡间隙/
/// 圆角外区域的点击，避免穿透到外层 backdrop 误关菜单。
class MenuCellColumn extends StatelessWidget {
  const MenuCellColumn({
    super.key,
    required this.cells,
  });

  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var index = 0; index < cells.length; index++) {
      if (index > 0) {
        children.add(const SizedBox(height: menuCellGap));
      }
      children.add(cells[index]);
    }
    return GestureDetector(
      // 2026-12-16：气泡之间现在是 8dp 的空气隙，若不加吸收层，点在间隙或
      // 圆角外区域会穿透到菜单外层的 backdrop，直接关闭整个菜单（子菜单
      // 打开时还会先收起子菜单）。这里用不透明命中区包住整列气泡，让
      // 「点在气泡间隙」不触发任何菜单关闭；子级 InkWell 命中更深，点击
      // 与长按仍优先由对应单元格处理。
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
