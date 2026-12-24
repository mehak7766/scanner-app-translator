import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud_service.dart';
import 'models.dart';

/// Single global app state (languages, history, favourites, settings).
class AppState extends ChangeNotifier {
  late SharedPreferences _p;

  Lang from = languages[0];
  Lang to = langByCode('ur');
  List<HistoryItem> history = [];
  bool darkMode = false;
  bool autoSave = true;
  bool onboarded = false;
  int ocrScript = 0; // index into TextRecognitionScript.values

  List<HistoryItem> get favorites => history.where((h) => h.favorite).toList();

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    from = langByCode(_p.getString('from') ?? 'auto');
    to = langByCode(_p.getString('to') ?? 'ur');
    darkMode = _p.getBool('dark') ?? false;
    autoSave = _p.getBool('autosave') ?? true;
    onboarded = _p.getBool('onboarded') ?? false;
    ocrScript = _p.getInt('ocr') ?? 0;
    final raw = _p.getString('history');
    if (raw != null) {
      try {
        history = (jsonDecode(raw) as List)
            .map((e) => HistoryItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        history = [];
      }
    }
  }

  void _persist() {
    _p.setString('from', from.code);
    _p.setString('to', to.code);
    _p.setBool('dark', darkMode);
    _p.setBool('autosave', autoSave);
    _p.setBool('onboarded', onboarded);
    _p.setInt('ocr', ocrScript);
    _p.setString('history', jsonEncode(history.map((h) => h.toJson()).toList()));
    notifyListeners();
  }

  Map<String, dynamic> _settingsMap() => {
        'from': from.code,
        'to': to.code,
        'dark': darkMode,
        'autosave': autoSave,
        'ocr': ocrScript,
      };

  /// Saves settings to Supabase (does nothing when signed out).
  void _pushSettings() => CloudService.saveSettings(_settingsMap());

  void setFrom(Lang l) { from = l; _persist(); _pushSettings(); }
  void setTo(Lang l) { to = l; _persist(); _pushSettings(); }
  void swap() {
    if (from.code == 'auto') return;
    final t = from;
    from = to;
    to = t;
    _persist();
    _pushSettings();
  }

  void setDark(bool v) { darkMode = v; _persist(); _pushSettings(); }
  void setAutoSave(bool v) { autoSave = v; _persist(); _pushSettings(); }
  void setOcrScript(int v) { ocrScript = v; _persist(); _pushSettings(); }
  void finishOnboarding() { onboarded = true; _persist(); }

  void addHistory(HistoryItem i) {
    history.insert(0, i);
    _persist();
    CloudService.upsert(i);
  }

  void toggleFav(HistoryItem i) {
    i.favorite = !i.favorite;
    if (!history.any((h) => h.id == i.id)) history.insert(0, i);
    _persist();
    CloudService.upsert(i);
  }

  void delete(String id) {
    history.removeWhere((h) => h.id == id);
    _persist();
    CloudService.remove(id);
  }

  void clearHistory() {
    history.clear();
    _persist();
    CloudService.removeAll();
  }

  /// Merges local history with the signed-in user's cloud history.
  /// Local-only items are uploaded; on a conflict the cloud copy wins.
  Future<void> syncWithCloud() async {
    if (!AuthService.signedIn) return;
    try {
      // 1) settings: cloud copy wins; if none exists yet, upload ours
      final s = await CloudService.fetchSettings();
      if (s != null) {
        if (s['from'] is String) from = langByCode(s['from'] as String);
        if (s['to'] is String) to = langByCode(s['to'] as String);
        if (s['dark'] is bool) darkMode = s['dark'] as bool;
        if (s['autosave'] is bool) autoSave = s['autosave'] as bool;
        if (s['ocr'] is num) ocrScript = (s['ocr'] as num).toInt();
      } else {
        _pushSettings();
      }
      // 2) history
      final remote = await CloudService.fetch();
      final remoteIds = remote.map((e) => e.id).toSet();
      final localOnly =
          history.where((h) => !remoteIds.contains(h.id)).toList();
      for (final h in localOnly) {
        await CloudService.upsert(h);
      }
      final byId = <String, HistoryItem>{};
      for (final h in history) {
        byId[h.id] = h;
      }
      for (final r in remote) {
        byId[r.id] = r;
      }
      final merged = byId.values.toList();
      merged.sort((a, b) => b.time.compareTo(a.time));
      history = merged;
      _persist();
    } catch (_) {
      // offline: try again next time
    }
  }

  /// Signs out and clears this device's copy (it stays in the cloud).
  Future<void> signOutAccount() async {
    await AuthService.signOut();
    history = [];
    _persist();
  }
}

final appState = AppState();
