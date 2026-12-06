# BoilieLab Mobile - Flutter App

Application mobile Flutter pour l'API BoilieLab (gestion de recettes de bouillettes - pêche à la carpe).

## 🚀 Fonctionnalités

- **Authentification JWT** : Login, Register, Refresh token automatique
- **Recettes** : Liste, détail, création, édition avec versioning
- **Ingrédients** : Bibliothèque avec stock, catégories, alertes
- **Sessions de pêche** : Tests terrain, résultats, conditions
- **Synchronisation Offline-First** : Pull/Push incrémental, résolution conflits
- **Base locale (Drift/SQLite)** : Accès hors-ligne complet
- **Stockage sécurisé** : Tokens chiffrés (flutter_secure_storage)

## 📱 Architecture

```
lib/
├── main.dart                      # Entry point
├── src/
│   ├── app/                       # App config, routes, theme
│   ├── core/
│   │   ├── network/               # Dio, Retrofit, API config
│   │   ├── storage/               # Secure storage (tokens)
│   │   ├── database/              # Drift local database
│   │   ├── di/                    # Dependency injection
│   │   └── utils/                 # Helpers
│   ├── features/
│   │   ├── auth/                  # Auth feature (login/register)
│   │   ├── recipes/               # Recettes CRUD
│   │   ├── ingredients/           # Ingrédients bibliothèque
│   │   ├── sessions/              # Sessions pêche
│   │   └── sync/                  # Synchronisation offline-first
│   └── shared/
│       ├── models/                # Freezed models + JSON
│       └── widgets/               # UI components réutilisables
```

## ⚙️ Prérequis

- **Flutter SDK** ≥ 3.19
- **Dart** ≥ 3.3
- **Android Studio** / **VS Code** avec extensions Flutter
- **Backend BoilieLab** en cours d'exécution (voir README principal)

## 🛠️ Installation

```bash
# 1. Aller dans le dossier mobile
cd D:\BoilieLab\boilielab_mobile

# 2. Installer les dépendances
flutter pub get

# 3. Générer le code (Freezed, JSON, Retrofit, Drift)
flutter pub run build_runner build --delete-conflicting-outputs

# 4. Lancer sur émulateur/appareil
flutter run
```

## 🔧 Configuration

### URL de l'API (IMPORTANT)

Modifiez `lib/src/core/network/api_config.dart` selon votre configuration :

```dart
// Pour l'émulateur Android (par défaut)
static const String baseUrl = 'http://10.0.2.2:5000';

// Pour un VRAI téléphone Android (même WiFi que le PC)
// Remplacez par l'IP de votre PC (ex: 192.168.1.42)
static const String baseUrl = 'http://192.168.1.42:5000';

// Pour iOS Simulator
static const String baseUrl = 'http://localhost:5000';
```

**Trouver l'IP de votre PC :**
```powershell
# Windows
ipconfig | findstr IPv4

# Linux/Mac
ifconfig | grep inet
```

### Génération de code (après modification des modèles)

```bash
# Watch mode (recommandé pendant le développement)
flutter pub run build_runner watch --delete-conflicting-outputs

# One-shot
flutter pub run build_runner build --delete-conflicting-outputs
```

## 📦 Build APK

### Debug APK (pour test)
```bash
flutter build apk --debug
# Sortie: build/app/outputs/flutter-apk/app-debug.apk
```

### Release APK (pour distribution)
```bash
flutter build apk --release
# Sortie: build/app/outputs/flutter-apk/app-release.apk
```

### App Bundle (pour Play Store)
```bash
flutter build appbundle --release
# Sortie: build/app/outputs/bundle/release/app-release.aab
```

## 📱 Installation sur téléphone

### Option 1 : Via USB (Debug)
```bash
# Téléphone connecté en USB, mode développeur activé
flutter install
```

### Option 2 : Transfert fichier (Release)
1. Build release : `flutter build apk --release`
2. Transférer `build/app/outputs/flutter-apk/app-release.apk` sur le téléphone
3. Ouvrir le fichier APK sur le téléphone pour installer
4. Autoriser "Sources inconnues" si demandé

### Option 3 : Partage direct
- Upload APK sur Google Drive / WeTransfer
- Lien de téléchargement sur téléphone

## 🔄 Synchronisation Offline-First

L'app implémente le pattern **Offline-First** :

1. **Local First** : Toutes les opérations (CRUD) vont en base locale (Drift/SQLite)
2. **Queue** : Les changements non synchronisés sont mis en file d'attente
3. **Pull** : Récupère les modifs serveur depuis `last_sync`
4. **Push** : Envoie la queue locale vers le serveur
5. **Conflits** : Détection version (optimistic locking) + résolution UI (server/client/merged)

### Utilisation
```dart
// Sync manuelle
final syncService = ref.read(syncServiceProvider);
await syncService.pull(full: false); // Incrémentiel
await syncService.push();

// Auto-sync (quand online)
await syncService.autoSync();
```

## 🧪 Tests

```bash
# Tests unitaires
flutter test

# Tests avec couverture
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

## 📋 TODO / Prochaines étapes

- [ ] Écran liste recettes avec pagination/recherche
- [ ] Écran détail recette (ingredients, étapes, versions)
- [ ] Formulaire création/édition recette
- [ ] Écran ingrédients bibliothèque (stock, alertes)
- [ ] Écran sessions pêche
- [ ] Écran synchronisation (historique, queue, conflits UI)
- [ ] Paramètres (changer serveur, logout, thème)
- [ ] Notifications push (Firebase)
- [ ] Tests d'intégration

## 🐛 Dépannage

### Erreur "Connection refused"
- Vérifiez que le backend tourne : `python run.py` sur le PC
- Vérifiez l'IP dans `api_config.dart`
- Pare-feu Windows : autoriser le port 5000

### Erreur build_runner
```bash
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

### Base de données locale corrompue
```bash
flutter run --purge-persistent-cache
# Ou désinstaller/réinstaller l'app
```

## 📄 Licence

Projet privé - BoilieLab

---

**Développé avec ❤️ pour les passionnés de pêche à la carpe 🎣**