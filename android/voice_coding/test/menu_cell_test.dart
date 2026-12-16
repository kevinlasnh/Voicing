import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicing/app_theme.dart';
import 'package:voicing/menu_cell.dart';

/// 独立气泡单元格回归测试（2026-12-16：更多功能菜单/设备子菜单不再用
/// 整块面板 + 分割线，改为每个选项/设备一个独立气泡）。
///
/// 关键契约：
/// 1. 相邻气泡的纵向间距统一等于 menuCellGap（= AppSpacing.sm = 8dp），
///    与「更多功能操作」按钮下沿到「刷新连接」气泡上沿的既有间距一致；
/// 2. 每个气泡沿用原菜单浮层底色：surfaceRaised + 12dp 圆角；
/// 3. 点击、长按、设备选中叠加色（selectedTint）语义与旧面板一致；
/// 4. 气泡间隙与空态气泡会吸收点击，不会穿透到 backdrop 误关菜单。
void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 158, child: child),
        ),
      ),
    );
  }

  group('MenuCellColumn 气泡间距', () {
    testWidgets('相邻单元格间距固定为 menuCellGap（8dp），首尾不额外留空', (tester) async {
      await tester.pumpWidget(
        wrap(
          MenuCellColumn(
            key: const ValueKey('column'),
            cells: [
              for (var index = 0; index < 5; index++)
                MenuCell(
                  key: ValueKey('cell-$index'),
                  onTap: () {},
                  child: const Padding(
                    padding: EdgeInsets.all(AppSpacing.componentPadding),
                    child: SizedBox(height: 18),
                  ),
                ),
            ],
          ),
        ),
      );

      final rects = [
        for (var index = 0; index < 5; index++)
          tester.getRect(find.byKey(ValueKey('cell-$index'))),
      ];
      for (var index = 1; index < rects.length; index++) {
        expect(
          rects[index].top - rects[index - 1].bottom,
          menuCellGap,
          reason: '第 $index 与第 ${index - 1} 个气泡之间应为 menuCellGap',
        );
      }
      expect(menuCellGap, AppSpacing.sm);
      expect(menuCellGap, 8.0);
      expect(find.byType(Divider), findsNothing);
      expect(rects.first.width, 158, reason: '气泡应撑满整列宽度');

      final columnRect = tester.getRect(find.byKey(const ValueKey('column')));
      expect(columnRect.top, rects.first.top);
      expect(columnRect.bottom, rects.last.bottom);
    });
  });

  group('MenuCell 气泡样式与交互', () {
    testWidgets('使用 surfaceRaised + 12dp 圆角，并保留点击/长按', (tester) async {
      var taps = 0;
      var longPresses = 0;
      await tester.pumpWidget(
        wrap(
          MenuCell(
            key: const ValueKey('cell'),
            onTap: () => taps++,
            onLongPress: () => longPresses++,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.componentPadding),
              child: SizedBox(height: 18),
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(const ValueKey('cell')),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.surfaceRaised);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppSpacing.borderRadius),
      );
      expect(container.clipBehavior, Clip.antiAlias);

      await tester.tap(find.byKey(const ValueKey('cell')));
      expect(taps, 1);
      await tester.longPress(find.byKey(const ValueKey('cell')));
      expect(longPresses, 1);
    });

    testWidgets('选中设备行通过 overlayColor 叠加 selectedTint，底色保持 surfaceRaised',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          MenuCell(
            key: const ValueKey('selected-cell'),
            onTap: () {},
            overlayColor: AppColors.selectedTint,
            highlightColor: Colors.transparent,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.componentPadding),
              child: SizedBox(height: 18),
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(const ValueKey('selected-cell')),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.surfaceRaised);

      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const ValueKey('selected-cell')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.selectedTint);
    });

    testWidgets('气泡间隙与空态气泡吸收点击，不穿透到 backdrop；点击气泡本身仍生效', (tester) async {
      var backdropTaps = 0;
      var cellTaps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => backdropTaps++,
                    child: const ColoredBox(color: AppColors.scrim),
                  ),
                ),
                Positioned(
                  left: 100,
                  top: 100,
                  width: 158,
                  child: MenuCellColumn(
                    cells: [
                      MenuCell(
                        key: const ValueKey('cell-0'),
                        onTap: () => cellTaps++,
                        child: const Padding(
                          padding: EdgeInsets.all(AppSpacing.componentPadding),
                          child: SizedBox(height: 18),
                        ),
                      ),
                      MenuCell(
                        key: const ValueKey('cell-1'),
                        onTap: () => cellTaps++,
                        child: const Padding(
                          padding: EdgeInsets.all(AppSpacing.componentPadding),
                          child: SizedBox(height: 18),
                        ),
                      ),
                      const MenuCell(
                        key: ValueKey('empty-cell'),
                        child: Padding(
                          padding: EdgeInsets.all(AppSpacing.componentPadding),
                          child: SizedBox(height: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final first = tester.getRect(find.byKey(const ValueKey('cell-0')));
      final second = tester.getRect(find.byKey(const ValueKey('cell-1')));
      final empty = tester.getRect(find.byKey(const ValueKey('empty-cell')));

      // 点两个可点气泡之间的 8dp 间隙：点击被 MenuCellColumn 吸收。
      await tester
          .tapAt(Offset(first.center.dx, (first.bottom + second.top) / 2));
      expect(backdropTaps, 0);
      expect(cellTaps, 0);

      // 点可点气泡本身：正常触发 InkWell，不透传到 backdrop。
      await tester.tapAt(first.center);
      expect(cellTaps, 1);
      expect(backdropTaps, 0);

      // 点无 onTap 的空态气泡：同样被吸收，不会误关菜单。
      await tester.tapAt(empty.center);
      expect(backdropTaps, 0);
      expect(cellTaps, 1);

      // 点列外区域：仍能触发 backdrop（用于关闭菜单）。
      await tester.tapAt(const Offset(20, 20));
      expect(backdropTaps, 1);
    });
  });
}
