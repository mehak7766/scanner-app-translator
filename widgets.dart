import 'dart:ui';
import 'package:flutter/material.dart';
import 'app_state.dart';
import 'models.dart';

void snack(BuildContext c, String msg) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

String fmtTime(DateTime t) =>
    '${t.day}/${t.month}/${t.year}  ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

// ------------------------------------------------------------ brand palette
const kViolet = Color(0xFF6C5CE7);
const kIndigo = Color(0xFF3B2FBF);
const kCyan = Color(0xFF00D4C8);
const kPink = Color(0xFFFF6FAE);
const kMidnight = Color(0xFF0A0F24);

/// Violet -> cyan brand gradient used by headers, logo, buttons and cards.
const appGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF3B2FBF), Color(0xFF6C5CE7), Color(0xFF00D4C8)],
);

bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// Soft "aurora" background: three glowing colour orbs on a midnight / lavender base.
class AuroraBackground extends StatelessWidget {
  final Widget child;
  const AuroraBackground({super.key, required this.child});

  Widget _orb(Color c, double a, double size,
      {double? top, double? left, double? right, double? bottom}) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
                colors: [c.withValues(alpha: a), c.withValues(alpha: 0)]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final a = dark ? 0.55 : 0.30;
    return Stack(children: [
      Positioned.fill(
          child: ColoredBox(
              color: dark ? kMidnight : const Color(0xFFF4F1FF))),
      _orb(kViolet, a, 380, top: -140, left: -110),
      _orb(kCyan, a, 320, top: 140, right: -150),
      _orb(kPink, a, 340, bottom: -150, left: -90),
      Positioned.fill(child: child),
    ]);
  }
}

/// Frosted-glass card (blur + translucent fill + thin light border).
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final base = dark ? Colors.white : kViolet;
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: base.withValues(alpha: dark ? 0.08 : 0.07),
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: r,
                border: Border.all(color: base.withValues(alpha: 0.2)),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Fade + slide-up entrance. Higher [index] = appears slightly later.
class FadeSlide extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlide({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + index * 110),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 28 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}

/// Animated app logo: gradient tile, scan corners, text lines and a moving laser.
class ScanLogo extends StatefulWidget {
  final double size;
  const ScanLogo({super.key, this.size = 80});
  @override
  State<ScanLogo> createState() => _ScanLogoState();
}

class _ScanLogoState extends State<ScanLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1700))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.size * 0.28),
        boxShadow: [
          BoxShadow(
              color: kViolet.withValues(alpha: 0.5),
              blurRadius: widget.size * 0.4,
              offset: Offset(0, widget.size * 0.12)),
        ],
      ),
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ScanPainter(_c.value)),
      ),
    );
  }
}

class _ScanPainter extends CustomPainter {
  final double t;
  _ScanPainter(this.t);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final tile = RRect.fromRectAndRadius(
        Offset.zero & s, Radius.circular(w * 0.28));
    canvas.drawRRect(tile, Paint()..shader = appGradient.createShader(Offset.zero & s));

    final m = w * 0.22, l = w * 0.17;
    final br = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(m, m + l)..lineTo(m, m)..lineTo(m + l, m)
      ..moveTo(w - m - l, m)..lineTo(w - m, m)..lineTo(w - m, m + l)
      ..moveTo(m, w - m - l)..lineTo(m, w - m)..lineTo(m + l, w - m)
      ..moveTo(w - m - l, w - m)..lineTo(w - m, w - m)..lineTo(w - m, w - m - l);
    canvas.drawPath(path, br);

    final ln = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    for (final e in [(0.40, 0.30), (0.50, 0.40), (0.60, 0.22)]) {
      canvas.drawLine(Offset(w * 0.32, w * e.$1),
          Offset(w * (0.32 + e.$2), w * e.$1), ln);
    }

    final y = m + (w - 2 * m) * t;
    canvas.drawLine(
      Offset(m * 0.75, y),
      Offset(w - m * 0.75, y),
      Paint()
        ..color = kPink
        ..strokeWidth = w * 0.035
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02),
    );
  }

  @override
  bool shouldRepaint(_ScanPainter o) => o.t != t;
}

/// Rounded gradient banner shown at the top of screens.
class GradientHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const GradientHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 28),
  });

  Widget _circle(double size, double a) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: Stack(children: [
        Container(
          width: double.infinity,
          padding: padding,
          decoration: const BoxDecoration(gradient: appGradient),
          child: child,
        ),
        Positioned(right: -40, top: -50, child: IgnorePointer(child: _circle(170, 0.10))),
        Positioned(left: -30, bottom: -60, child: IgnorePointer(child: _circle(130, 0.07))),
      ]),
    );
  }
}

/// From / swap / To language selector.
class LangBar extends StatelessWidget {
  const LangBar({super.key});

  Widget _dd(BuildContext context, Lang value, bool allowAuto,
      void Function(Lang) onChanged) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: 0.85),
        border: Border.all(color: cs.primary.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value.code,
          isExpanded: true,
          borderRadius: BorderRadius.circular(18),
          items: languages
              .where((l) => allowAuto || l.code != 'auto')
              .map((l) => DropdownMenuItem(value: l.code, child: Text(l.name)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(langByCode(v));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (_, __) => Row(children: [
        Expanded(child: _dd(context, appState.from, true, appState.setFrom)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Container(
            decoration: const BoxDecoration(
                gradient: appGradient, shape: BoxShape.circle),
            child: IconButton(
              icon: const Icon(Icons.swap_horiz, color: Colors.white),
              onPressed: appState.swap,
            ),
          ),
        ),
        Expanded(child: _dd(context, appState.to, false, appState.setTo)),
      ]),
    );
  }
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  Widget _item(BuildContext c, IconData i, String label, String route) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: appGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(i, size: 20, color: Colors.white),
        ),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        onTap: () {
          final nav = Navigator.of(c);
          nav.pop(); // close drawer
          if (route == '/home') {
            nav.popUntil(ModalRoute.withName('/home'));
          } else {
            nav.pushNamed(route);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(padding: EdgeInsets.zero, children: [
        GradientHeader(
          padding: EdgeInsets.fromLTRB(
              20, MediaQuery.of(context).padding.top + 24, 20, 24),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScanLogo(size: 62),
              SizedBox(height: 14),
              Text('Text Scanner & Translator',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              SizedBox(height: 2),
              Text('Scan  •  Translate  •  Speak',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _item(context, Icons.home_rounded, 'Home', '/home'),
        _item(context, Icons.camera_alt_rounded, 'Camera Translator', '/camera'),
        _item(context, Icons.mic_rounded, 'Voice Translator', '/voice'),
        _item(context, Icons.language_rounded, 'Languages', '/languages'),
        _item(context, Icons.history_rounded, 'History', '/history'),
        _item(context, Icons.star_rounded, 'Favorites', '/favorites'),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Divider(),
        ),
        _item(context, Icons.settings_rounded, 'Settings', '/settings'),
      ]),
    );
  }
}

/// Camera scan frame: glowing corner brackets with a laser line sweeping up and down.
class ScanFrame extends StatefulWidget {
  final double width, height;
  const ScanFrame({super.key, this.width = 280, this.height = 200});
  @override
  State<ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<ScanFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2000))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => CustomPaint(
        size: Size(widget.width, widget.height),
        painter: _FramePainter(Curves.easeInOut.transform(_c.value)),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  final double t;
  _FramePainter(this.t);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, l = 34.0;
    final br = Paint()
      ..color = kCyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final p = Path()
      ..moveTo(0, l)..lineTo(0, 0)..lineTo(l, 0)
      ..moveTo(w - l, 0)..lineTo(w, 0)..lineTo(w, l)
      ..moveTo(0, h - l)..lineTo(0, h)..lineTo(l, h)
      ..moveTo(w - l, h)..lineTo(w, h)..lineTo(w, h - l);
    canvas.drawPath(p, br);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(18)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
    final y = 8 + (h - 16) * t;
    canvas.drawRect(
      Rect.fromLTWH(8, y - 16, w - 16, 16),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kPink.withValues(alpha: 0), kPink.withValues(alpha: 0.35)],
        ).createShader(Rect.fromLTWH(8, y - 16, w - 16, 16)),
    );
    canvas.drawLine(
      Offset(8, y),
      Offset(w - 8, y),
      Paint()
        ..color = kPink
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  @override
  bool shouldRepaint(_FramePainter o) => o.t != t;
}

/// Expanding pulse rings behind [child] while [active] (used for the mic button).
class PulseRings extends StatefulWidget {
  final bool active;
  final Widget child;
  final Color color;
  final double size;
  const PulseRings(
      {super.key,
      required this.active,
      required this.child,
      this.color = kPink,
      this.size = 56});
  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        if (widget.active)
          for (final off in const [0.0, 0.5])
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) {
                  final v = (_c.value + off) % 1.0;
                  return Transform.scale(
                    scale: 1 + 1.3 * v,
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.color.withValues(alpha: 0.4 * (1 - v)),
                      ),
                    ),
                  );
                },
              ),
            ),
        widget.child,
      ],
    );
  }
}
