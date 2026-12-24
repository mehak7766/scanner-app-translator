import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

/// Set to true in main() once Supabase.initialize succeeds.
/// If it stays false the app simply works offline-only.
bool cloudReady = false;

class CloudError implements Exception {
  final String message;
  CloudError(this.message);
  @override
  String toString() => message;
}

SupabaseClient get _db => Supabase.instance.client;

// ------------------------------------------------------------------ Auth
class AuthService {
  static User? get _user => cloudReady ? _db.auth.currentUser : null;

  static String? get email => _user?.email;
  static bool get signedIn => _user != null;

  static Stream<String?> get emailStream => cloudReady
      ? _db.auth.onAuthStateChange.map((s) => s.session?.user.email)
      : Stream<String?>.empty();

  static Future<void> signIn(String email, String password) =>
      _run(() => _db.auth
          .signInWithPassword(email: email.trim(), password: password));

  /// Returns true when the user is signed in right away, false when the
  /// project requires email confirmation first.
  static Future<bool> register(String email, String password) =>
      _run(() async {
        final res =
            await _db.auth.signUp(email: email.trim(), password: password);
        final ids = res.user?.identities;
        if (res.session == null && ids != null && ids.isEmpty) {
          throw CloudError('An account with this email already exists.');
        }
        return res.session != null;
      });

  static Future<void> resetPassword(String email) =>
      _run(() => _db.auth.resetPasswordForEmail(email.trim()));

  static Future<void> signOut() async {
    if (cloudReady) await _db.auth.signOut();
  }

  static Future<T> _run<T>(Future<T> Function() f) async {
    if (!cloudReady) {
      throw CloudError('Cloud backup is not set up on this build.');
    }
    try {
      return await f();
    } on CloudError {
      rethrow;
    } on AuthRetryableFetchException {
      throw CloudError('No internet connection. Please try again.');
    } on AuthException catch (e) {
      throw CloudError(_msg(e));
    } catch (_) {
      throw CloudError('Something went wrong. Please try again.');
    }
  }

  static String _msg(AuthException e) {
    final m = e.message.toLowerCase();
    if (e.statusCode == '429' || m.contains('rate limit') || m.contains('security purposes')) {
      return 'Too many attempts. Please wait and try again.';
    }
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return 'Incorrect email or password.';
    }
    if (m.contains('not confirmed')) {
      return 'Please confirm your email first (check your inbox).';
    }
    if (m.contains('already registered') || m.contains('already exists')) {
      return 'An account with this email already exists.';
    }
    if (m.contains('password')) {
      return 'Password must be at least 6 characters.';
    }
    if (m.contains('email')) {
      return 'Please enter a valid email address.';
    }
    return 'Authentication failed. Please try again.';
  }
}

// ------------------------------------------------- Supabase (Postgres) sync
/// Tables: public.history (one row per translation), public.settings (one row per user).
/// Row Level Security makes every user see only their own rows (see supabase/schema.sql).
class CloudService {
  static String? get _uid => cloudReady ? _db.auth.currentUser?.id : null;

  static Map<String, dynamic> _row(HistoryItem i, String uid) => {
        'user_id': uid,
        'id': i.id,
        'source': i.source,
        'translated': i.translated,
        'from_lang': i.from,
        'to_lang': i.to,
        'favorite': i.favorite,
        'created_at': i.time.toUtc().toIso8601String(),
      };

  static HistoryItem _item(Map<String, dynamic> r) => HistoryItem(
        id: r['id'] as String,
        source: r['source'] as String,
        translated: r['translated'] as String,
        from: r['from_lang'] as String,
        to: r['to_lang'] as String,
        time: DateTime.parse(r['created_at'] as String).toLocal(),
        favorite: r['favorite'] as bool? ?? false,
      );

  /// Returns null when no settings are stored yet. May throw when offline.
  static Future<Map<String, dynamic>?> fetchSettings() async {
    final uid = _uid;
    if (uid == null) return null;
    final r = await _db
        .from('settings')
        .select('data')
        .eq('user_id', uid)
        .maybeSingle();
    final d = r?['data'];
    return d is Map ? Map<String, dynamic>.from(d) : null;
  }

  static Future<void> saveSettings(Map<String, dynamic> m) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.from('settings').upsert({
        'user_id': uid,
        'data': m,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
  }

  /// Calls the `translate` Edge Function (supabase/functions/translate).
  /// Returns null on any failure so the caller can use its fallback.
  static Future<String?> translate(String text, String from, String to) async {
    if (_uid == null) return null;
    try {
      final res = await _db.functions
          .invoke('translate', body: {'text': text, 'from': from, 'to': to})
          .timeout(const Duration(seconds: 20));
      final d = res.data;
      if (d is Map && d['text'] is String) return d['text'] as String;
    } catch (_) {}
    return null;
  }

  /// May throw (e.g. offline) - the caller handles it.
  static Future<List<HistoryItem>> fetch() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await _db
        .from('history')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    final out = <HistoryItem>[];
    for (final r in rows) {
      try {
        out.add(_item(r));
      } catch (_) {}
    }
    return out;
  }

  // The writes below never throw; a failed write is retried on the next sync.
  static Future<void> upsert(HistoryItem i) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.from('history').upsert(_row(i, uid), onConflict: 'user_id,id');
    } catch (_) {}
  }

  static Future<void> remove(String id) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.from('history').delete().eq('user_id', uid).eq('id', id);
    } catch (_) {}
  }

  static Future<void> removeAll() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.from('history').delete().eq('user_id', uid);
    } catch (_) {}
  }
}
