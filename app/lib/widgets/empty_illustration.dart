import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/motion.dart';
import 'package:scrcpy_connect/styles/theme.dart';

/// 空态插画的动作：先用 320 毫秒从两侧靠拢停稳（与首次添加插画一致），之后按场景
/// 动一个周期再静止，不持续重绘。
enum EmptyScene {
  /// 列表为空：前后两张卡片轻轻上下浮动。
  float,

  /// 传输：两张卡片之间的信号点来回流动，后卡片交替上移。
  transfer,

  /// 通知、提醒：前卡片像铃一样左右轻摆。
  sway,

  /// 搜索、发现：卡片后方的圆环向外扩散。
  pulse,

  /// 读取失败、不可用：停稳后轻摇一次，不循环。
  alert,
}

/// 画布 160、柔形圆 144（与「插图 · 设备靠近」37:2967 同一套比例）。
const _artSize = 160.0;
const _blobSize = 144.0;

/// 前卡片 72×64 放主图形；后卡片 56×68 只有线条。
const _frontSize = Size(72, 64);
const _backSize = Size(56, 68);
const _outline = 2.0;
const _glyphSize = 30.0;

const _settle = Duration(milliseconds: 320);
const _loop = Duration(milliseconds: 3200);
const _loopCycles = 1;

/// 空态插画：`primary-container` 圆形柔形上，一张带主图形的卡片与一张线稿卡片。
class EmptyIllustration extends HookWidget {
  const EmptyIllustration({
    super.key,
    required this.icon,
    this.scene = EmptyScene.float,
  });

  final IconData icon;
  final EmptyScene scene;

  @override
  Widget build(BuildContext context) {
    final reduced = reduceMotionOf(context);
    final settle = useAnimationController(
      duration: _settle,
      initialValue: reduced ? 1 : 0,
    );
    final loop = useAnimationController(duration: _loop);
    useEffect(() {
      if (reduced) {
        settle.value = 1;
        loop.stop();
        loop.value = 0;
        return null;
      }
      // 只在入场正常播完时接上循环；离开页面会取消入场，此时控制器已释放。
      settle.forward().then((_) {
        if (scene == EmptyScene.alert) {
          loop.duration = const Duration(milliseconds: 520);
          loop.forward(from: 0);
        } else {
          // 周期末相位与起点相同，停下时不跳变。
          loop.repeat(count: _loopCycles);
        }
      });
      return null;
    }, [reduced, scene]);
    final colors = AppColors.of(context);
    // 两张卡片只在主题或图形变化时构建；动画帧不重建它们。
    final backCard = RepaintBoundary(
      child: _SketchCard(
        size: _backSize,
        child: _Lines(colors: colors),
      ),
    );
    final frontCard = RepaintBoundary(
      child: _SketchCard(
        size: _frontSize,
        child: Center(
          child: Icon(icon, size: _glyphSize, color: colors.primary),
        ),
      ),
    );
    // 插画逐帧重绘只限在自己的图层里，不连带所在页面一起重绘。
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: _artSize,
          child: AnimatedBuilder(
            animation: Listenable.merge([settle, loop]),
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(settle.value);
              final phase = loop.value * 2 * math.pi;
              final idle = reduced ? 0.0 : 1.0;
              double float(double offset) =>
                  math.sin(phase + offset) * 3 * idle;
              var frontAngle = lerpDouble(-14, -6, t)!;
              var backAngle = lerpDouble(16, 9, t)!;
              var frontDy = 0.0;
              var backDy = 0.0;
              var ring = 0.0;
              switch (scene) {
                case EmptyScene.float:
                  frontDy = float(0);
                  backDy = float(math.pi * .6);
                case EmptyScene.transfer:
                  frontDy = float(0);
                  backDy = -4 * math.max(0, math.sin(phase)) * idle;
                case EmptyScene.sway:
                  // 前两拍摆动，之后静止，避免持续晃动分散注意。
                  final swing = loop.value < .35
                      ? math.sin(loop.value / .35 * 4 * math.pi) *
                            (1 - loop.value / .35)
                      : 0.0;
                  frontAngle += swing * 10 * idle;
                case EmptyScene.pulse:
                  ring = loop.value * idle;
                  frontDy = float(0) * .5;
                case EmptyScene.alert:
                  final shake = loop.isAnimating || loop.value > 0
                      ? math.sin(loop.value * 6 * math.pi) * (1 - loop.value)
                      : 0.0;
                  frontAngle += shake * 6 * idle;
              }
              Widget card({
                required Offset from,
                required Offset to,
                required double angle,
                required double dy,
                required Widget child,
                Key? key,
              }) {
                final at = Offset.lerp(from, to, t)!;
                // 循环里只改绘制变换，不重新布局；卡片内容是固定的重绘边界，逐帧只合成。
                return Positioned(
                  key: key,
                  left: at.dx,
                  top: at.dy,
                  child: Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.rotate(
                      angle: angle * math.pi / 180,
                      child: child,
                    ),
                  ),
                );
              }

              final dotProgress = scene == EmptyScene.transfer && !reduced
                  ? loop.value
                  : null;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: (_artSize - _blobSize) / 2,
                    top: (_artSize - _blobSize) / 2,
                    child: Container(
                      width: _blobSize,
                      height: _blobSize,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  if (scene == EmptyScene.pulse)
                    for (final offset in const [0.0, .5])
                      _Ring(
                        progress: (ring + offset) % 1,
                        visible: !reduced,
                        color: colors.primary,
                      ),
                  card(
                    key: const ValueKey('empty-back-card'),
                    from: const Offset(104, 18),
                    to: const Offset(88, 26),
                    angle: backAngle,
                    dy: backDy,
                    child: backCard,
                  ),
                  for (final (index, dot) in _dots.indexed)
                    Positioned(
                      left: dot.x,
                      top: dot.y,
                      child: Opacity(
                        opacity: dotProgress == null
                            ? lerpDouble(dot.from, 1, t)!
                            : .35 +
                                  .65 *
                                      math.max(
                                        0,
                                        math.cos(
                                          (dotProgress - index / 3) *
                                              2 *
                                              math.pi,
                                        ),
                                      ),
                        child: Container(
                          width: dot.size,
                          height: dot.size,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  card(
                    key: const ValueKey('empty-front-card'),
                    from: const Offset(8, 86),
                    to: const Offset(20, 70),
                    angle: frontAngle,
                    dy: frontDy,
                    child: frontCard,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

const _dots = [
  (x: 92.0, y: 104.0, size: 4.0, from: .38),
  (x: 100.0, y: 112.0, size: 6.0, from: .38),
  (x: 110.0, y: 118.0, size: 8.0, from: 0.0),
];

class _SketchCard extends StatelessWidget {
  const _SketchCard({required this.size, required this.child});
  final Size size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: size.width,
      height: size.height,
      decoration: ShapeDecoration(
        color: colors.card,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(DesignTokens.roundedMd),
          ),
          side: BorderSide(color: colors.primary, width: _outline),
        ),
      ),
      child: child,
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines({required this.colors});
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, Color color) => Container(
      width: width,
      height: 4,
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    );
    return Padding(
      padding: const EdgeInsets.all(DesignTokens.spacingSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DesignTokens.spacingXs + 2,
        children: [
          bar(24, colors.primary),
          bar(32, colors.primaryContainer),
          bar(28, colors.primaryContainer),
          bar(18, colors.primaryContainer),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.progress,
    required this.visible,
    required this.color,
  });
  final double progress;
  final bool visible;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final size = lerpDouble(72, 152, progress)!;
    return Positioned(
      left: 56 - size / 2 + 20,
      top: 102 - size / 2,
      child: IgnorePointer(
        child: Opacity(
          opacity: visible ? (1 - progress) * .5 : 0,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: _outline),
            ),
          ),
        ),
      ),
    );
  }
}
