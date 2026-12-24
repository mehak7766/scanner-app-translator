import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import '../app_state.dart';
import '../models.dart';
import '../services.dart';
import '../widgets.dart';

/// Runs OCR on [path]; opens the editor if text was found.
Future<void> processImage(BuildContext context, String path) async {
  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );
  String text = '';
  try {
    text = await OcrService.read(path);
  } catch (_) {
    text = '';
  }
  nav.pop(); // close loading dialog
  if (text.isEmpty) {
    messenger.showSnackBar(const SnackBar(
        content: Text('No text found. Try a clearer image with better light.')));
    return;
  }
  nav.push(MaterialPageRoute(
      builder: (_) => EditorScreen(initialText: text, imagePath: path)));
}

Future<void> pickFromGallery(BuildContext context) async {
  try {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null || !context.mounted) return;
    await processImage(context, f.path);
  } catch (_) {
    if (context.mounted) snack(context, 'Could not open the gallery.');
  }
}

// ---------------------------------------------------------------- Camera
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _c;
  String? _err;
  bool _busy = false, _flash = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _err = null;
    final st = await Permission.camera.request();
    if (!st.isGranted) {
      if (mounted) {
        setState(() => _err =
            'Camera permission was denied. Allow it in Settings to scan text.');
      }
      return;
    }
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        if (mounted) setState(() => _err = 'No camera found on this device.');
        return;
      }
      final c = CameraController(cams.first, ResolutionPreset.high,
          enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _c = c);
    } catch (_) {
      if (mounted) setState(() => _err = 'Could not start the camera.');
    }
  }

  Future<void> _capture() async {
    final c = _c;
    if (c == null || _busy || !c.value.isInitialized) return;
    setState(() => _busy = true);
    try {
      final f = await c.takePicture();
      if (mounted) await processImage(context, f.path);
    } catch (_) {
      if (mounted) snack(context, 'Could not capture the image.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _toggleFlash() async {
    try {
      await _c?.setFlashMode(_flash ? FlashMode.off : FlashMode.torch);
      setState(() => _flash = !_flash);
    } catch (_) {}
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Camera Translator'),
        actions: [
          if (c != null)
            IconButton(
                icon: Icon(_flash ? Icons.flash_on : Icons.flash_off),
                onPressed: _toggleFlash),
        ],
      ),
      body: _err != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.no_photography,
                      color: Colors.white70, size: 64),
                  const SizedBox(height: 12),
                  Text(_err!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white)),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: () {
                        setState(() => _err = null);
                        _init();
                      },
                      child: const Text('Try again')),
                  TextButton(
                      onPressed: openAppSettings,
                      child: const Text('Open Settings')),
                  TextButton(
                      onPressed: () => pickFromGallery(context),
                      child: const Text('Use Gallery instead')),
                ]),
              ),
            )
          : c == null
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  Expanded(
                    child: Stack(alignment: Alignment.center, children: [
                      Center(child: CameraPreview(c)),
                      const IgnorePointer(child: ScanFrame()),
                      const Positioned(
                        bottom: 24,
                        child: Text('Place the text inside the frame',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                shadows: [
                                  Shadow(color: Colors.black87, blurRadius: 6)
                                ])),
                      ),
                    ]),
                  ),
                  Container(
                    color: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            iconSize: 36,
                            color: Colors.white,
                            icon: const Icon(Icons.photo_library),
                            onPressed: () => pickFromGallery(context),
                          ),
                          GestureDetector(
                            onTap: _capture,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _busy ? Colors.grey : Colors.white,
                                border: Border.all(color: kCyan, width: 4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 48),
                        ]),
                  ),
                ]),
    );
  }
}

// ---------------------------------------------------------------- Editor
class EditorScreen extends StatefulWidget {
  final String initialText;
  final String? imagePath;
  const EditorScreen({super.key, required this.initialText, this.imagePath});
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final TextEditingController _ctl =
      TextEditingController(text: widget.initialText);
  bool _loading = false;

  Future<void> _translate() async {
    final text = _ctl.text.trim();
    if (text.isEmpty) {
      snack(context, 'Please enter or scan some text first.');
      return;
    }
    setState(() => _loading = true);
    try {
      final item = await translateAndSave(text);
      if (!mounted) return;
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => ResultScreen(item: item)));
    } catch (e) {
      if (mounted) snack(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanned Text Editor')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (widget.imagePath != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(widget.imagePath!),
                height: 160, fit: BoxFit.cover),
          ),
        const SizedBox(height: 12),
        const LangBar(),
        const SizedBox(height: 12),
        TextField(
          controller: _ctl,
          minLines: 6,
          maxLines: 12,
          decoration: const InputDecoration(
            labelText: 'Text (you can correct mistakes)',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _loading ? null : _translate,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.translate),
          label: Text(_loading ? 'Translating...' : 'Translate'),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Result
class ResultScreen extends StatelessWidget {
  final HistoryItem item;
  const ResultScreen({super.key, required this.item});

  Widget _card(BuildContext c, String title, String text, {bool big = false}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: TextStyle(
                  color: Theme.of(c).colorScheme.primary,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SelectableText(text, style: TextStyle(fontSize: big ? 20 : 16)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Result'),
        actions: [
          ListenableBuilder(
            listenable: appState,
            builder: (_, __) => IconButton(
              icon: Icon(item.favorite ? Icons.star : Icons.star_border),
              onPressed: () => appState.toggleFav(item),
            ),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _card(context, 'Scanned text (${item.from})', item.source),
        const SizedBox(height: 12),
        _card(context, 'Translation (${item.to})', item.translated, big: true),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Copy'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: item.translated));
                if (context.mounted) snack(context, 'Copied to clipboard');
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.share),
              label: const Text('Share'),
              onPressed: () => Share.share(item.translated),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.camera_alt),
          label: const Text('Retake'),
          onPressed: () {
            final nav = Navigator.of(context);
            nav.popUntil(ModalRoute.withName('/home'));
            nav.pushNamed('/camera');
          },
        ),
      ]),
    );
  }
}
