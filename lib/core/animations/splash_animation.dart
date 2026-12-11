import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/util/images.dart';

/// Animated eBoleia Motorista splash, reproduced natively from the Splash Kit
/// (`eBoleia_Motorista_Splash_Kit.zip`): orange background, black and white
/// corner curves, the logo, the "Motorista" badge, white location markers and
/// a dashed route.
///
/// Timeline (from the kit brief):
/// * 0-400 ms: logo fades in and scales 95% -> 100%.
/// * 400-800 ms: "Motorista" badge and origin marker appear.
/// * 800-1800 ms: the dashed route is drawn, a black dot travels along it and
///   the destination marker appears.
/// * after 1800 ms: the destination marker pulses and the dot keeps travelling
///   while the app initialises. Navigation away is driven by the app (no delay
///   is added here).
///
/// With "reduce motion" enabled the final composition is shown without motion.
/// All geometry uses the kit's 928 x 1648 artboard.
class SplashAnimation extends StatefulWidget {
  const SplashAnimation({super.key});

  @override
  State<SplashAnimation> createState() => _SplashAnimationState();
}

class _SplashAnimationState extends State<SplashAnimation> with TickerProviderStateMixin {
  static const Duration _introDuration = Duration(milliseconds: 1800);
  static const Duration _loopDuration = Duration(milliseconds: 1600);

  late final AnimationController _intro = AnimationController(vsync: this, duration: _introDuration);
  late final AnimationController _loop = AnimationController(vsync: this, duration: _loopDuration);

  late final Animation<double> _logoFade =
      CurvedAnimation(parent: _intro, curve: const Interval(0, 0.22, curve: Curves.easeOut));
  late final Animation<double> _logoScale = Tween<double>(begin: 0.95, end: 1).animate(
    CurvedAnimation(parent: _intro, curve: const Interval(0, 0.22, curve: Curves.easeOutCubic)),
  );
  late final Animation<double> _badge =
      CurvedAnimation(parent: _intro, curve: const Interval(0.22, 0.44, curve: Curves.easeOut));
  late final Animation<double> _route =
      CurvedAnimation(parent: _intro, curve: const Interval(0.44, 1, curve: Curves.easeInOut));

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _intro.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_reduceMotion && mounted) {
        _loop.repeat();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _loop.stop();
      _intro.value = 1;
    } else if (!_intro.isAnimating && _intro.value == 0) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'eBoleia Motorista',
      image: true,
      child: ColoredBox(
        color: AppColors.primary,
        child: LayoutBuilder(builder: (context, constraints) {
          final Size size = constraints.biggest;
          final _Artboard artboard = _Artboard(size);
          return Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: CustomPaint(painter: _CornerCurvesPainter(artboard))),
            RepaintBoundary(
                child: CustomPaint(
              painter: _RoutePainter(
                artboard: artboard,
                intro: _intro,
                loop: _loop,
                badge: _badge,
                route: _route,
                reduceMotion: _reduceMotion,
              ),
            )),
            Positioned.fromRect(
              rect: artboard.rect(_Artboard.logoRect),
              child: _SplitLogo(fade: _logoFade, scale: _logoScale, badge: _badge),
            ),
          ]);
        }),
      ),
    );
  }
}

/// Maps the kit artboard (928 x 1648) onto the screen.
///
/// The content (logo, route) is fitted and centred; the corner curves stay
/// anchored to the screen corners, so wide screens (web, tablets) keep the
/// composition without cropping the logo.
class _Artboard {
  static const double width = 928;
  static const double height = 1648;
  static const Rect logoRect = Rect.fromLTWH(73, 470, 782, 586);

  final Size screen;
  final double scale;
  final Offset origin;

  _Artboard(this.screen)
      : scale = math.min(screen.width / width, screen.height / height),
        origin = Offset(
          (screen.width - width * math.min(screen.width / width, screen.height / height)) / 2,
          (screen.height - height * math.min(screen.width / width, screen.height / height)) / 2,
        );

  Offset point(double x, double y) => origin + Offset(x * scale, y * scale);

  Rect rect(Rect r) =>
      Rect.fromLTWH(origin.dx + r.left * scale, origin.dy + r.top * scale, r.width * scale, r.height * scale);
}

/// The logo with its "Motorista" badge revealed separately (both halves come
/// from the same brand image, split at the transparent gap between them).
class _SplitLogo extends StatelessWidget {
  static const double _split = 344 / 480;

  final Animation<double> fade;
  final Animation<double> scale;
  final Animation<double> badge;

  const _SplitLogo({required this.fade, required this.scale, required this.badge});

  @override
  Widget build(BuildContext context) {
    final Widget image =
        Image.asset(Images.brandLogo, fit: BoxFit.contain, gaplessPlayback: true, excludeFromSemantics: true);
    return Stack(fit: StackFit.expand, children: [
      FadeTransition(
        opacity: fade,
        child: ScaleTransition(
          scale: scale,
          alignment: const Alignment(0, _split - 1),
          child: ClipRect(clipper: const _BandClipper(0, _split), child: image),
        ),
      ),
      FadeTransition(
        opacity: badge,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(badge),
          child: ClipRect(clipper: const _BandClipper(_split, 1), child: image),
        ),
      ),
    ]);
  }
}

/// Clips a child to a horizontal band, given as fractions of its height.
class _BandClipper extends CustomClipper<Rect> {
  final double top;
  final double bottom;

  const _BandClipper(this.top, this.bottom);

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, size.height * top, size.width, size.height * bottom);

  @override
  bool shouldReclip(_BandClipper oldClipper) => oldClipper.top != top || oldClipper.bottom != bottom;
}

class _CornerCurvesPainter extends CustomPainter {
  final _Artboard artboard;

  _CornerCurvesPainter(this.artboard);

  @override
  void paint(Canvas canvas, Size size) {
    final double k = artboard.scale;
    final Paint black = Paint()..color = AppColors.black;
    final Paint white = Paint()..color = AppColors.white;

    // Top-left corner, anchored to (0, 0).
    canvas.save();
    canvas.scale(k);
    canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(258, 0)
          ..cubicTo(191, 80, 91, 111, 0, 183)
          ..close(),
        black);
    canvas.drawPath(
        Path()
          ..moveTo(175, 114)
          ..quadraticBezierTo(282, 58, 322, 0)
          ..lineTo(370, 0)
          ..quadraticBezierTo(287, 76, 175, 114)
          ..close(),
        white);
    canvas.restore();

    // Bottom-right corner, anchored to the bottom-right of the screen.
    canvas.save();
    canvas.translate(size.width - _Artboard.width * k, size.height - _Artboard.height * k);
    canvas.scale(k);
    canvas.drawPath(
        Path()
          ..moveTo(928, 1504)
          ..quadraticBezierTo(784, 1554, 673, 1648)
          ..lineTo(928, 1648)
          ..close(),
        black);
    canvas.drawPath(
        Path()
          ..moveTo(520, 1648)
          ..quadraticBezierTo(658, 1553, 800, 1519)
          ..quadraticBezierTo(674, 1570, 594, 1648)
          ..close(),
        white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CornerCurvesPainter oldDelegate) => oldDelegate.artboard.screen != artboard.screen;
}

class _RoutePainter extends CustomPainter {
  final _Artboard artboard;
  final Animation<double> intro;
  final Animation<double> loop;
  final Animation<double> badge;
  final Animation<double> route;
  final bool reduceMotion;

  _RoutePainter({
    required this.artboard,
    required this.intro,
    required this.loop,
    required this.badge,
    required this.route,
    required this.reduceMotion,
  }) : super(repaint: Listenable.merge([intro, loop]));

  static const Offset _origin = Offset(171, 1199);
  static const Offset _destination = Offset(746, 1064);
  static const double _routeOffsetY = 120;

  Path _routePath() => Path()
    ..moveTo(191, 1227)
    ..cubicTo(320, 1150, 342, 1174, 420, 1188)
    // "S" segments of the kit path, with the reflected control points expanded.
    ..cubicTo(498, 1202, 548, 1207, 600, 1168)
    ..cubicTo(652, 1129, 676, 1120, 720, 1121);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(artboard.origin.dx, artboard.origin.dy);
    canvas.scale(artboard.scale);
    // Keep the route clear of the logo badge (the logo fills its kit frame).
    canvas.translate(0, _routeOffsetY);

    final double routeProgress = route.value;
    final ui.PathMetric metric = _routePath().computeMetrics().first;

    // Dashed route, drawn progressively.
    final Paint dash = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final double drawn = metric.length * routeProgress;
    const double dashLength = 16;
    const double gapLength = 12;
    // While looping, the dashes flow towards the destination.
    final double phase = reduceMotion ? 0 : loop.value * (dashLength + gapLength);
    for (double d = -phase; d < drawn; d += dashLength + gapLength) {
      final double start = math.max(0, d);
      final double end = math.min(drawn, d + dashLength);
      if (end > start) canvas.drawPath(metric.extractPath(start, end), dash);
    }

    // Origin marker (phase 2).
    _drawPin(canvas, _origin, 0.59, badge.value);

    // Destination marker: appears with the route, then pulses.
    final double destinationIn = Curves.easeOutBack.transform(((routeProgress - 0.6) / 0.4).clamp(0, 1).toDouble());
    if (destinationIn > 0) {
      if (intro.isCompleted && !reduceMotion) {
        final double t = loop.value;
        final Paint pulse = Paint()..color = AppColors.white.withValues(alpha: 0.35 * (1 - t));
        canvas.drawCircle(_destination + const Offset(0, 58), 18 + 34 * t, pulse);
      }
      _drawPin(canvas, _destination, destinationIn, destinationIn.clamp(0, 1).toDouble());
    }

    // Black dot travelling along the route.
    if (routeProgress > 0) {
      final double along = intro.isCompleted && !reduceMotion ? loop.value : routeProgress;
      final ui.Tangent? tangent = metric.getTangentForOffset(metric.length * along);
      if (tangent != null) {
        canvas.drawCircle(tangent.position, 11, Paint()..color = AppColors.white);
        canvas.drawCircle(tangent.position, 7.5, Paint()..color = AppColors.black);
      }
    }

    canvas.restore();
  }

  /// White location pin from the kit (`location_pin.svg`), drawn around [at].
  void _drawPin(Canvas canvas, Offset at, double scale, double opacity) {
    if (opacity <= 0 || scale <= 0) return;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(scale);
    final Paint paint = Paint()..color = AppColors.white.withValues(alpha: opacity.clamp(0, 1).toDouble());
    final Path pin = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(0, -36)
      ..arcToPoint(const Offset(31, -5), radius: const Radius.circular(31))
      ..cubicTo(31, 12, 0, 46, 0, 46)
      ..cubicTo(0, 46, -31, 12, -31, -5)
      ..arcToPoint(const Offset(0, -36), radius: const Radius.circular(31))
      ..close()
      ..addOval(Rect.fromCircle(center: const Offset(0, -6), radius: 15));
    canvas.drawPath(pin, paint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 58), width: 34, height: 12), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) =>
      oldDelegate.artboard.screen != artboard.screen || oldDelegate.reduceMotion != reduceMotion;
}
