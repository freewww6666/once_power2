import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/l10n.dart';

import 'loading.dart';

/// 图片 / 视频加载失败的占位：纯代码绘制的「类型图标 + 警示角标」，
/// 图片用相片图标、视频用播放图标，一眼能区分是哪一种加载失败。
class ErrorImage extends StatelessWidget {
  const ErrorImage({
    super.key,
    this.isPreview = false,
    this.isVideo = false,
    required this.file,
  });

  final bool isPreview;
  final bool isVideo;
  final String file;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final ({double size, double scale}) metric = placeholderMetrics(
          constraints,
          isPreview: isPreview,
          isError: true,
        );
        final double textScale = placeholderTextScale(metric.scale);
        final double textSize = (isPreview ? 14 : 12) * textScale;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: metric.size,
              height: metric.size,
              child: CustomPaint(
                painter: _ErrorPainter(
                  color: theme.colorScheme.error,
                  badgeText: theme.colorScheme.onError,
                  isVideo: isVideo,
                ),
              ),
            ),
            SizedBox(height: (isPreview ? 12 : 4) * textScale),
            if (isPreview) ...[
              Stack(
                children: <Widget>[
                  Text(
                    file,
                    style: TextStyle(
                      fontSize: textSize,
                      fontWeight: FontWeight.bold,
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 6 * textScale
                        ..color = Colors.white,
                    ),
                  ),
                  Text(
                    file,
                    style: TextStyle(
                      fontSize: textSize,
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12 * textScale),
            ],
            Text(
              tr(AppL10n.error),
              style: TextStyle(
                fontSize: textSize,
                color: isPreview ? Colors.white : null,
                fontFamily: ThemeConfig.font,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ErrorPainter extends CustomPainter {
  const _ErrorPainter({
    required this.color,
    required this.badgeText,
    required this.isVideo,
  });

  final Color color;
  final Color badgeText;
  final bool isVideo;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double stroke = w * 0.07;
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color;

    // 主体类型图标，右下角留给警示角标。
    final Rect g = Rect.fromLTWH(w * 0.05, h * 0.10, w * 0.72, h * 0.58);
    final RRect frame = RRect.fromRectAndRadius(g, Radius.circular(w * 0.12));
    canvas.drawRRect(frame, line);

    if (isVideo) {
      // 播放三角
      final double s = g.height * 0.30;
      final Path play = Path()
        ..moveTo(g.center.dx - s * 0.45, g.center.dy - s)
        ..lineTo(g.center.dx + s * 0.85, g.center.dy)
        ..lineTo(g.center.dx - s * 0.45, g.center.dy + s)
        ..close();
      canvas.drawPath(play, Paint()..color = color);
    } else {
      // 相片里的太阳 + 远山
      canvas.save();
      canvas.clipRRect(frame);
      canvas.drawCircle(
        Offset(g.right - w * 0.16, g.top + h * 0.16),
        w * 0.06,
        Paint()..color = color,
      );
      final Path mountain = Path()
        ..moveTo(g.left + w * 0.05, g.bottom - h * 0.06)
        ..lineTo(g.left + w * 0.26, g.top + h * 0.28)
        ..lineTo(g.left + w * 0.40, g.bottom - h * 0.16)
        ..lineTo(g.left + w * 0.52, g.top + h * 0.32)
        ..lineTo(g.right - w * 0.05, g.bottom - h * 0.06);
      canvas.drawPath(
        mountain,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 0.8
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
      canvas.restore();
    }

    // 右下角警示角标：实心圆 + 感叹号
    final Offset badge = Offset(w * 0.74, h * 0.72);
    final double rb = w * 0.19;
    canvas.drawCircle(badge, rb, Paint()..color = color);
    final Paint mark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rb * 0.34
      ..strokeCap = StrokeCap.round
      ..color = badgeText;
    canvas.drawLine(
      Offset(badge.dx, badge.dy - rb * 0.46),
      Offset(badge.dx, badge.dy + rb * 0.10),
      mark,
    );
    canvas.drawCircle(
      Offset(badge.dx, badge.dy + rb * 0.48),
      rb * 0.17,
      Paint()..color = badgeText,
    );
  }

  @override
  bool shouldRepaint(_ErrorPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.badgeText != badgeText ||
      oldDelegate.isVideo != isVideo;
}
