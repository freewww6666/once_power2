import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/l10n.dart';

/// 加载 / 错误占位按所在图片、视频区域的大小等比缩放。
///
/// 网格里 Constraints 的上限就是格子尺寸（用户改「图片大小」后格子会变），
/// 预览里上限是屏幕。base 是默认格子 / 预览下的原始尺寸，比例按两者标定：
/// 默认格子（136）约 34，预览（600 高）约 60~72。
({double size, double scale}) placeholderMetrics(
  BoxConstraints constraints, {
  required bool isPreview,
  required bool isError,
}) {
  final double base = isError ? (isPreview ? 72 : 34) : (isPreview ? 56 : 32);
  final double ratio = isPreview ? (isError ? 0.12 : 0.10) : 0.25;
  final double shortest = math.min(constraints.maxWidth, constraints.maxHeight);
  final double size = shortest.isFinite
      ? (shortest * ratio).clamp(base * 0.6, base * 3.0)
      : base;
  return (size: size, scale: size / base);
}

/// 配套文字的缩放比：图标可以放大 3 倍，文字别跟着撑满格子。
double placeholderTextScale(double scale) => scale.clamp(0.85, 1.8);

/// 延迟出现的加载占位。
///
/// 视频 / 图片初始化常常几十毫秒就完成，这时候占位闪一下反而比空白更晃眼。
/// 等 [delay] 过了还没加载好才真正画出 [child]；加载快的话这个组件在被替换前
/// 就 dispose 了，定时器一起取消，屏幕上一帧占位都不会出现。
///
/// 和占位组件一样接管整块可用空间，显示 / 不显示都不会让布局跳动。
class DelayedLoading extends StatefulWidget {
  const DelayedLoading({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 200),
  });

  final Widget child;

  /// 超过这个时间还在加载才显示。200ms 是人眼察觉不到「闪一下」的阈值。
  final Duration delay;

  @override
  State<DelayedLoading> createState() => _DelayedLoadingState();
}

class _DelayedLoadingState extends State<DelayedLoading> {
  Timer? _timer;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _show ? widget.child : const SizedBox.expand();
}

/// 图片（含 svg / avif）加载中的占位：旋转边框 + 居中图片图标。
class ImageLoading extends StatelessWidget {
  const ImageLoading({super.key, required this.isPreview});

  final bool isPreview;

  @override
  Widget build(BuildContext context) =>
      _PaintedLoading(isPreview: isPreview, kind: _LoadingKind.image);
}

/// 视频加载中的占位：旋转边框 + 居中播放图标。
class VideoLoading extends StatelessWidget {
  const VideoLoading({super.key, required this.isPreview});

  final bool isPreview;

  @override
  Widget build(BuildContext context) =>
      _PaintedLoading(isPreview: isPreview, kind: _LoadingKind.video);
}

enum _LoadingKind { image, video }

class _PaintedLoading extends StatefulWidget {
  const _PaintedLoading({required this.isPreview, required this.kind});

  final bool isPreview;
  final _LoadingKind kind;

  @override
  State<_PaintedLoading> createState() => _PaintedLoadingState();
}

class _PaintedLoadingState extends State<_PaintedLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final ({double size, double scale}) metric = placeholderMetrics(
          constraints,
          isPreview: widget.isPreview,
          isError: false,
        );
        final double textScale = placeholderTextScale(metric.scale);
        final Color color = Theme.of(context).colorScheme.primary;
        final Widget indicator = SizedBox(
          width: metric.size,
          height: metric.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) => CustomPaint(
              painter: _LoadingPainter(
                color: color,
                progress: _controller.value,
                strokeWidth: (widget.isPreview ? 3.5 : 2.5) * metric.scale,
                kind: widget.kind,
              ),
            ),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: Center(child: indicator)),
            Text(
              tr(AppL10n.loading),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontSize: 12 * textScale),
            ),
          ],
        );
      },
    );
  }
}

class _LoadingPainter extends CustomPainter {
  const _LoadingPainter({
    required this.color,
    required this.progress,
    required this.strokeWidth,
    required this.kind,
  });

  final Color color;
  final double progress;
  final double strokeWidth;
  final _LoadingKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    // 底轨
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = color.withValues(alpha: 0.12),
    );

    // 匀速旋转的边框弧
    final Paint arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: <Color>[color.withValues(alpha: 0), color],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * math.pi * 2);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 1.25, false, arcPaint);
    canvas.restore();

    if (kind == _LoadingKind.video) {
      _paintPlay(canvas, center, radius);
    } else {
      _paintImage(canvas, center, radius);
    }
  }

  /// 视频：中间播放三角，随进度轻微呼吸。
  void _paintPlay(Canvas canvas, Offset center, double radius) {
    final double pulse = 0.88 + 0.12 * math.sin(progress * math.pi * 2);
    final double s = radius * 0.48 * pulse;
    final Path play = Path()
      ..moveTo(center.dx - s * 0.55, center.dy - s)
      ..lineTo(center.dx + s * 0.95, center.dy)
      ..lineTo(center.dx - s * 0.55, center.dy + s)
      ..close();
    canvas.drawPath(play, Paint()..color = color.withValues(alpha: 0.85));
  }

  /// 图片：中间相片小图标（外框 + 太阳 + 远山）。
  void _paintImage(Canvas canvas, Offset center, double radius) {
    final double gw = radius * 1.12;
    final double gh = gw * 0.78;
    final Rect g = Rect.fromCenter(center: center, width: gw, height: gh);
    final RRect frame = RRect.fromRectAndRadius(g, Radius.circular(gw * 0.14));
    final double gs = strokeWidth * 0.55;
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = gs
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.9);
    canvas.drawRRect(frame, line);

    canvas.save();
    canvas.clipRRect(frame);
    canvas.drawCircle(
      Offset(g.right - gw * 0.22, g.top + gh * 0.30),
      gw * 0.085,
      Paint()..color = color.withValues(alpha: 0.75),
    );
    final Path mountain = Path()
      ..moveTo(g.left + gw * 0.08, g.bottom - gh * 0.12)
      ..lineTo(g.left + gw * 0.36, g.top + gh * 0.46)
      ..lineTo(g.left + gw * 0.54, g.bottom - gh * 0.30)
      ..lineTo(g.left + gw * 0.70, g.top + gh * 0.54)
      ..lineTo(g.right - gw * 0.08, g.bottom - gh * 0.12);
    canvas.drawPath(
      mountain,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = gs
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.75),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoadingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.kind != kind;
}
