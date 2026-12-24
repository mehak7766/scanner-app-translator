import 'dart:async';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:translator/translator.dart';
import 'app_state.dart';
import 'cloud_service.dart';
import 'models.dart';

class AppError implements Exception {
  final String message;
  AppError(this.message);
  @override
  String toString() => message;
}

class OcrService {
  /// Extracts text from an image file using Google ML Kit.
  static Future<String> read(String path) async {
    final recognizer = TextRecognizer(
        script: TextRecognitionScript
            .values[appState.ocrScript.clamp(0, TextRecognitionScript.values.length - 1)]);
    try {
      final result =
          await recognizer.processImage(InputImage.fromFilePath(path));
      return result.text.trim();
    } finally {
      await recognizer.close();
    }
  }
}

class TranslationService {
  static final _translator = GoogleTranslator();

  /// Signed-in users translate through our Supabase Edge Function.
  /// Guests, or any backend failure, fall back to the on-device client below.
  static Future<String> translate(String text, Lang from, Lang to) async {
    if (AuthService.signedIn) {
      final r = await CloudService.translate(text, from.code, to.code);
      if (r != null && r.isNotEmpty) return r;
    }
    return _translateLocal(text, from, to);
  }

  static Future<String> _translateLocal(
      String text, Lang from, Lang to) async {
    try {
      final r = await _translator
          .translate(text, from: from.code, to: to.code)
          .timeout(const Duration(seconds: 20));
      return r.text;
    } on TimeoutException {
      throw AppError('Request timed out. Check your internet connection.');
    } catch (e) {
      final s = e.toString();
      if (s.contains('SocketException') ||
          s.contains('ClientException') ||
          s.contains('host lookup')) {
        throw AppError('No internet connection. Please connect and try again.');
      }
      throw AppError('Translation failed. Please try again.');
    }
  }
}

/// Translates [text] with the selected languages and saves it to history
/// (if auto-save is on). Returns the created item.
Future<HistoryItem> translateAndSave(String text) async {
  final out = await TranslationService.translate(text, appState.from, appState.to);
  final item = HistoryItem(
    id: DateTime.now().microsecondsSinceEpoch.toString(),
    source: text,
    translated: out,
    from: appState.from.name,
    to: appState.to.name,
    time: DateTime.now(),
  );
  if (appState.autoSave) appState.addHistory(item);
  return item;
}
