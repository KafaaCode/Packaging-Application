# Frip Trading — Flutter app

Customer + Admin app (admin UI appears automatically when the account has role `admin`).

## Setup
```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1   # Android emulator -> host machine
```
For a real device / production use your server URL, e.g. `--dart-define=API_BASE_URL=https://example.com/api/v1`.

## Stack
Riverpod (3.x, `legacy` StateNotifier) · dio · go_router (role-based redirect) · flutter_secure_storage (token) ·
shared_preferences (theme) · easy_localization (en, ar, nl, fr, tr; Arabic is RTL) · google_fonts (Inter / Cairo).

## Notes
- No real payment: the Pay screen is visual only and calls `POST /orders/checkout` with `payment_method = mock`.
- Not included: Firebase push (`firebase_messaging`) — needs your Firebase project files; add them, then send the token to `PUT /profile/fcm-token`.
- nl / fr / tr translation files cover key UI strings only; missing keys fall back to English. English and Arabic are complete.
- Splash uses an icon placeholder instead of the Frip world-map logo (no asset was provided) — drop the logo in `assets/` and use it in `SplashScreen` / `LoginScreen`.
- iOS needs a Mac to build; `NSPhotoLibraryUsageDescription` is already set.
