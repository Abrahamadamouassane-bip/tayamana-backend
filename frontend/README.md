# School App — Frontend Flutter

## Structure

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # Router + app setup
├── core/
│   ├── constants/               # Colors, routes
│   ├── network/api_client.dart  # All API calls
│   ├── session/                 # JWT + user persistence
│   ├── theme/                   # AppTheme (Material 3)
│   └── widgets/                 # Shared widgets
└── features/
    ├── auth/                    # Login, code, create password
    ├── admin/                   # Full admin dashboard
    ├── teacher/                 # Classes, notes, devoirs, présences
    ├── parent/                  # Suivi enfants
    └── student/                 # Notes, devoirs, emploi du temps
```

## Setup

1. **Installer Flutter** ≥ 3.19
2. **Configurer Firebase** (pour les push notifications) :
   - Créer un projet Firebase
   - Ajouter `google-services.json` (Android) dans `android/app/`
   - Ajouter `GoogleService-Info.plist` (iOS) dans `ios/Runner/`
3. **URL du backend** : modifier `defaultValue` dans `api_client.dart`
4. `flutter pub get`
5. `flutter run`

## Build pour les stores

```bash
# Android (Play Store)
flutter build appbundle --release

# iOS (App Store)
flutter build ipa --release
```

## Variables d'environnement

Passer l'URL du backend au build time :

```bash
flutter build appbundle --dart-define=API_BASE_URL=https://votre-backend.railway.app/api
```
