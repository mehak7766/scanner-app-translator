# Text Scanner & Translator

Flutter app that scans text with the camera/gallery (OCR), translates it, supports voice input and keeps a history. **Backend: Supabase** (accounts, cloud sync, server-side translation).

## Features
- Camera / gallery OCR (Google ML Kit, on-device)
- Translation between 12 languages + auto-detect
- Voice input, history, favourites, share
- **Supabase backend:** email/password accounts, cloud history & settings sync across devices, translation through an Edge Function
- Works offline / as guest: without an account everything is stored locally and translation uses an on-device fallback

## UI design - "Aurora Glass"
Midnight / lavender base with glowing violet-cyan-pink aurora orbs, frosted-glass cards, an animated scan logo (moving laser), staggered entrance animations, a bento-style home screen with a "Recent" strip, an animated scan frame on the camera screen and pulsing rings on the mic button. Light and dark mode. Shared pieces live in `lib/widgets.dart` (`AuroraBackground`, `GlassCard`, `FadeSlide`, `ScanLogo`, `ScanFrame`, `PulseRings`), theme in `lib/main.dart`.

## Architecture
| Layer | Tech | Where |
|---|---|---|
| Frontend | Flutter / Dart | `lib/` (`screens/`, `widgets.dart`) |
| App logic | ChangeNotifier state | `lib/app_state.dart`, `lib/services.dart` |
| Auth | Supabase Auth (email + password) | `lib/cloud_service.dart` (`AuthService`), `lib/screens/login.dart` |
| Database | Supabase Postgres | tables `history`, `settings` (`supabase/schema.sql`) |
| Server code | Supabase Edge Function (Deno) | `supabase/functions/translate/index.ts` (Google Cloud Translation API) |
| Security | Row Level Security | each user can read/write only their own rows |

Flow: Scan/Voice -> `translateAndSave()` -> signed in? Edge Function `translate` : on-device fallback -> saved to local storage + Supabase.

## Setup
1. Create a project at https://supabase.com. Copy the **Project URL** and the **publishable key** `sb_publishable_...` (Project Settings -> API Keys; the legacy anon key also works) into `lib/supabase_config.dart`
   (or run with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`).
2. Dashboard -> SQL Editor -> paste and run `supabase/schema.sql` (creates the tables and security policies).
3. Dashboard -> Authentication -> Providers: Email is on by default. For a quick demo you can turn **Confirm email** off; if it stays on, the app tells the user to confirm the email first.
4. Run the app:
   ```
   flutter pub get
   flutter run
   ```
5. (Optional) server-side translation - needs a Google Cloud Translation API key:
   ```
   npm install -g supabase
   supabase login
   supabase link --project-ref YOUR_PROJECT_REF
   supabase secrets set GOOGLE_TRANSLATE_API_KEY=YOUR_KEY
   supabase functions deploy translate
   ```
   Without step 5 the app still works (history/settings sync + fallback translation).

Password-reset emails open the **Site URL** set in Authentication -> URL Configuration.

## Project structure
```
lib/main.dart              app entry, Supabase init, theme, routes
lib/supabase_config.dart   project URL + anon key
lib/app_state.dart         settings, history, cloud sync
lib/services.dart          OCR + translation (Edge Function with fallback)
lib/cloud_service.dart     Auth + Postgres + Edge Function client
lib/widgets.dart           design system (aurora, glass, animations)
lib/screens/               intro, home, scan, voice, history, settings, login
supabase/schema.sql        tables + Row Level Security
supabase/functions/        Edge Function backend
```
