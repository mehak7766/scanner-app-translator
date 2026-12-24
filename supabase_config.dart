/// Supabase project keys.
/// Paste your own values (Supabase dashboard -> Project Settings -> API),
/// or pass them with --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// SUPABASE_ANON_KEY accepts the new publishable key (sb_publishable_...) or the legacy anon key.
/// Both are safe to ship in the app; Row Level Security protects the data.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL',
    defaultValue: 'https://YOUR-PROJECT-ID.supabase.co');
const supabaseAnonKey =
    String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: 'YOUR-ANON-KEY');

bool get supabaseConfigured =>
    !supabaseUrl.contains('YOUR-PROJECT-ID') &&
    !supabaseAnonKey.startsWith('YOUR-');
