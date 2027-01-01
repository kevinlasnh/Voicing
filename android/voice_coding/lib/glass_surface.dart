import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 一次绘制静态折射边缘，内容层仍由 Material 接收点击和水波纹。
/// 大输入区只在顶部保留柔光，避免输入法和光标变化时重复模糊整屏。
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.color = AppColors.surface,
    this.editor = false,
    this.floating = false,
  });

  final Widget child;
  final Color color;
  final bool editor;
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final radius = editor ? 18.0 : AppSpacing.borderRadius;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        // 滚动菜单的外阴影容易在滚动窗口边缘截断，只给常驻控件投影。
        boxShadow: floating
            ? null
            : const [
                BoxShadow(
                  offset: Offset(0, 5),
                  blurRadius: 13,
                  color: AppColors.shadow,
                ),
              ],
      ),
      child: CustomPaint(
        painter: _GlassPainter(editor: editor, radius: radius),
        foregroundPainter:
            _GlassPainter(editor: editor, radius: radius, rim: true),
        child: child,
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter({
    required this.editor,
    required this.radius,
    this.rim = false,
  });

  final bool editor;
  final bool rim;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 2) return;
    final bounds = Offset.zero & size;
    final edge = RRect.fromRectAndRadius(bounds, Radius.circular(radius));
    final paint = Paint();
    if (!rim) {
      // 上缘狭窄高光、下方暗面与底部反射分开，文字所在的中部保持稳定对比度。
      final glaze = editor
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x123E6F9F), Color(0x02000000), Color(0x0D82A3D0)],
              stops: [0, .48, 1],
            )
          : const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x28EBF6FF),
                Color(0x12D5E8FF),
                Color(0x03749ACE),
                Color(0x12000000),
                Color(0x135777A0)
              ],
              stops: [0, .11, .49, .86, 1],
            );
      canvas.drawRRect(edge, paint..shader = glaze.createShader(bounds));
      final sheen = Rect.fromLTWH(0, 0, size.width, editor ? 120 : size.height);
      paint.shader = const RadialGradient(
        center: Alignment(-.7, -1.05),
        radius: .86,
        colors: [Color(0x1398C5FF), Color(0x0098C5FF)],
      ).createShader(sheen);
      canvas.drawRRect(edge, paint);
      return;
    }
    // 一条内描边仅在迎光的左上角与反光的右下角提亮，不侵占内容布局。
    final rimGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        editor ? const Color(0x67DAEBFF) : const Color(0xA8EFF9FF),
        const Color(0x26DBEBFF),
        const Color(0x1085A5D7),
        const Color(0x1CE3FAFF),
        const Color(0x60B3D6FF),
      ],
      stops: const [0, .24, .54, .82, 1],
    );
    canvas.drawRRect(
        edge.deflate(.5),
        paint
          ..shader = rimGradient.createShader(bounds)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_GlassPainter oldDelegate) =>
      oldDelegate.editor != editor ||
      oldDelegate.rim != rim ||
      oldDelegate.radius != radius;
}
