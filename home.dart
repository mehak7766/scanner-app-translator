import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';
import 'scan.dart';

const _native = {
  'ur': '\u0627\u0631\u062f\u0648',
  'ar': '\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
  'hi': '\u0939\u093f\u0928\u094d\u0926\u0940',
};

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const l = 26.0;
    for (final c in [
      [0.0, 0.0, 1.0, 1.0],
      [s.width, 0.0, -1.0, 1.0],
      [0.0, s.height, 1.0, -1.0],
      [s.width, s.height, -1.0, -1.0],
    ]) {
      canvas.drawPath(
          Path()
            ..moveTo(c[0], c[1] + c[3] * l)
            ..lineTo(c[0], c[1])
            ..lineTo(c[0] + c[2] * l, c[1]),
          p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  BoxDecoration _cardDeco(List<Color> colors) => BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors),
        boxShadow: [
          BoxShadow(
              color: colors.last.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 10)),
        ],
      );

  Widget _card(int i, List<Color> colors, VoidCallback onTap, Widget child,
      {double? height}) {
    return FadeSlide(
      index: i,
      child: Container(
        height: height,
        decoration: _cardDeco(colors),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: child),
        ),
      ),
    );
  }

  Widget _title(String t, String sub) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]);

  Widget _langSide(BuildContext context, String label, Lang value,
      bool allowAuto, void Function(Lang) onChanged, bool showNative) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return Expanded(
      child: Stack(alignment: Alignment.centerLeft, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(color: fg.withValues(alpha: 0.6), fontSize: 12)),
          const SizedBox(height: 2),
          Row(children: [
            Flexible(
              child: Text(value.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            if (showNative && _native[value.code] != null) ...[
              const SizedBox(width: 6),
              Text(_native[value.code]!,
                  style: const TextStyle(
                      color: Color(0xFF00A99D), fontWeight: FontWeight.w700)),
            ],
          ]),
        ]),
        // invisible dropdown on top handles the selection
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: DropdownButton<String>(
              value: value.code,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              items: languages
                  .where((l) => allowAuto || l.code != 'auto')
                  .map((l) =>
                      DropdownMenuItem(value: l.code, child: Text(l.name)))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(langByCode(v));
              },
            ),
          ),
        ),
      ]),
    );
  }

  Widget _langCard(BuildContext context) {
    return FadeSlide(
      index: 1,
      child: ListenableBuilder(
        listenable: appState,
        builder: (_, __) => GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(children: [
            _langSide(context, 'From', appState.from, true, appState.setFrom,
                false),
            GestureDetector(
              onTap: appState.swap,
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: const BoxDecoration(
                    gradient: appGradient, shape: BoxShape.circle),
                child: const Icon(Icons.swap_horiz,
                    color: Colors.white, size: 22),
              ),
            ),
            const SizedBox(width: 16),
            _langSide(
                context, 'To', appState.to, false, appState.setTo, true),
            const Icon(Icons.keyboard_arrow_down),
          ]),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    return _card(
      2,
      const [Color(0xFF3B2FBF), Color(0xFF6C5CE7)],
      () => Navigator.pushNamed(context, '/camera'),
      SizedBox(
        height: 280,
        child: Stack(children: [
          // scan frame + sample card
          Positioned(
            left: 22,
            right: 22,
            top: 22,
            height: 140,
            child: Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _CornersPainter())),
              Center(
                child: Transform.rotate(
                  angle: 0.05,
                  child: Container(
                    width: 250,
                    height: 112,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: const Color(0xFFFFF4E6),
                        borderRadius: BorderRadius.circular(14)),
                    child: Column(children: [
                      Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: const Color(0xFF5B4BDB),
                            borderRadius: BorderRadius.circular(10)),
                        child: const Text('\u062a\u0627\u0632\u06c1 \u0622\u0645 \u06a9\u0627 \u062c\u0648\u0633',
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 4),
                      const Text('Made to order',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: Color(0xFF2A2340))),
                      const Text('Ask for less sugar',
                          style:
                              TextStyle(fontSize: 11, color: Colors.black54)),
                    ]),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 56,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: kPink,
                    boxShadow: [
                      BoxShadow(
                          color: kPink.withValues(alpha: 0.8), blurRadius: 10)
                    ],
                  ),
                ),
              ),
            ]),
          ),
          Positioned(
            left: 22,
            bottom: 20,
            right: 90,
            child: ListenableBuilder(
              listenable: appState,
              builder: (_, __) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Camera Translator',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('Point at any text and read it in ${appState.to.name}',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13)),
                  ]),
            ),
          ),
          Positioned(
            right: 18,
            bottom: 18,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2)),
              child: const Icon(Icons.camera_alt_rounded,
                  color: Colors.white, size: 26),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _gallery(BuildContext context) => _card(
        3,
        const [Color(0xFF00A99D), Color(0xFF00D4C8)],
        () => pickFromGallery(context),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Stack(children: [
            const Positioned(
                left: 0,
                top: 0,
                child: Icon(Icons.photo_size_select_actual_outlined,
                    color: Colors.white, size: 24)),
            Positioned(
              right: 0,
              top: 0,
              child: Transform.rotate(
                angle: 0.12,
                child: Container(
                  width: 52,
                  height: 62,
                  decoration: BoxDecoration(
                      color: const Color(0xFF8E7CFF),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.notes_rounded,
                      color: Colors.white, size: 28),
                ),
              ),
            ),
            Positioned(
              right: 38,
              top: 4,
              child: Container(
                width: 54,
                height: 50,
                decoration: BoxDecoration(
                    color: const Color(0xFFFFC857),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.landscape_rounded,
                    color: Colors.white, size: 30),
              ),
            ),
            Align(
                alignment: Alignment.bottomLeft,
                child: _title('Gallery', 'Pick an image')),
          ]),
        ),
        height: 150,
      );

  Widget _voice(BuildContext context) {
    const bars = [10.0, 18.0, 30.0, 14.0, 36.0, 22.0, 30.0, 12.0, 24.0, 10.0];
    return _card(
      4,
      const [Color(0xFFD63384), Color(0xFFFF6FAE)],
      () => Navigator.pushNamed(context, '/voice'),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Stack(children: [
          const Positioned(
              left: 0,
              top: 0,
              child: Icon(Icons.mic_rounded, color: Colors.white, size: 26)),
          Positioned(
            right: 0,
            top: 0,
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              for (final h in bars)
                Container(
                  width: 3,
                  height: h,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2)),
                ),
            ]),
          ),
          Align(
              alignment: Alignment.bottomLeft,
              child: _title('Voice', 'Speak to translate')),
        ]),
      ),
      height: 150,
    );
  }

  Widget _typeText(BuildContext context) => _card(
        5,
        const [Color(0xFFF59E0B), Color(0xFFFFC857)],
        () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const EditorScreen(initialText: ''))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.edit_note_rounded,
                        color: Color(0xFF2A2340), size: 22),
                    const Text('Type Text',
                        style: TextStyle(
                            color: Color(0xFF2A2340),
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                    const Text('Translate anything you type',
                        style:
                            TextStyle(color: Color(0xFF4A3B1A), fontSize: 12)),
                  ]),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: const Color(0xFF2A2340),
                  borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white),
            ),
          ]),
        ),
        height: 96,
      );

  Widget _preview(BuildContext context, int i, IconData icon, String label,
      List<Color> colors, String route, String line1, String line2) {
    return _card(
      i,
      colors,
      () => Navigator.pushNamed(context, route),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                    child: Text(label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800))),
                Icon(icon, color: Colors.white, size: 22),
              ]),
              const SizedBox(height: 4),
              Text(line1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              const Spacer(),
              Text(line2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600)),
            ]),
      ),
      height: 130,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Colors.white : kIndigo;
    final muted = dark ? Colors.white70 : Colors.black54;
    return AuroraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: fg,
          titleTextStyle:
              TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700),
          title: const Text('Text Scanner & Translator'),
        ),
        drawer: const AppDrawer(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
          children: [
            FadeSlide(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello \u{1F44B}',
                      style: TextStyle(color: muted, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('Scan, translate and\nunderstand anything.',
                      style: TextStyle(
                          color: fg,
                          fontSize: 28,
                          height: 1.15,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _langCard(context),
            const SizedBox(height: 16),
            _hero(context),
            const SizedBox(height: 14),
            SizedBox(
              height: 150,
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _gallery(context)),
                    const SizedBox(width: 14),
                    Expanded(child: _voice(context)),
                  ]),
            ),
            const SizedBox(height: 14),
            _typeText(context),
            const SizedBox(height: 14),
            ListenableBuilder(
              listenable: appState,
              builder: (_, __) {
                final h =
                    appState.history.isEmpty ? null : appState.history.first;
                final fav = appState.favorites;
                return SizedBox(
                  height: 130,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _preview(
                            context,
                            6,
                            Icons.history_rounded,
                            'History',
                            const [Color(0xFF4F46E5), Color(0xFF818CF8)],
                            '/history',
                            h?.source ?? 'Where is the station?',
                            h?.translated ?? '\u0627\u0633\u0679\u06cc\u0634\u0646 \u06a9\u06c1\u0627\u06ba \u06c1\u06d2\u061f'),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _preview(
                            context,
                            7,
                            Icons.star_rounded,
                            'Favorites',
                            const [Color(0xFFE11D48), Color(0xFFFB7185)],
                            '/favorites',
                            fav.isEmpty ? 'Thank you' : fav.first.source,
                            fav.isEmpty
                                ? '\u0634\u06a9\u0631\u06cc\u06c1'
                                : fav.first.translated),
                      ),
                    ]));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Languages')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Source and target language',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        const LangBar(),
        const SizedBox(height: 24),
        const Text('Supported languages',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final Lang l in languages.where((l) => l.code != 'auto'))
              Chip(label: Text(l.name), avatar: const Icon(Icons.language, size: 16)),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton(
            onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ]),
    );
  }
}
