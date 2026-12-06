import 'package:flutter/material.dart';
import 'widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});
  final Widget next;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3400));
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        Navigator.of(context).pushReplacement(fadeRoute(widget.next));
      }
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _seg(double t, double a, double b, Curve curve) =>
      Interval(a, b, curve: curve).transform(t);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final logoIn = _seg(t, .05, .30, Curves.easeOutBack);
          final titleIn = _seg(t, .12, .40, Curves.easeOutCubic);
          final tagIn = _seg(t, .30, .52, Curves.easeOutCubic);
          final out = _seg(t, .78, 1.0, Curves.easeInCubic);
          final vis = (1 - out).clamp(0.0, 1.0);

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.lerp(
                    const Alignment(-1, -1), const Alignment(-.3, -1), t)!,
                end: Alignment.lerp(
                    const Alignment(1, 1), const Alignment(.3, 1), t)!,
                stops: const [0, .55, 1],
                colors: const [
                  Color(0xFF0F172A),
                  Color(0xFF312E81),
                  Color(0xFF7C5CFF)
                ],
              ),
            ),
            child: Center(
              child: Opacity(
                opacity: vis,
                child: Transform.translate(
                  offset: Offset(0, -18 * out),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Transform.scale(
                      scale: .6 + .4 * logoIn,
                      child: Opacity(
                        opacity: logoIn.clamp(0.0, 1.0),
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withAlpha(36),
                            border:
                                Border.all(color: Colors.white.withAlpha(60)),
                          ),
                          child: const Icon(Icons.receipt_long_rounded,
                              color: Colors.white, size: 36),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Opacity(
                      opacity: titleIn.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - titleIn)),
                        child: Transform.scale(
                          scale: .92 + .08 * titleIn + .06 * out,
                          child: const Text('Split The Bill',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Opacity(
                      opacity: tagIn.clamp(0.0, 1.0),
                      child: const Text('Patungan tanpa ribet',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                              letterSpacing: .3)),
                    ),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
