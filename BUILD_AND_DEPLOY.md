# Guide de Build et Déploiement

## 🔨 Build de l'application avec les nouvelles notifications

### Étape 1 : Nettoyer le projet

```bash
# Nettoyer les builds précédents
flutter clean

# Nettoyer le cache Android
cd android
./gradlew clean
cd ..

# Récupérer les dépendances
flutter pub get
```

### Étape 2 : Vérifier que les icônes sont générées

```bash
# Vérifier que les icônes de notification existent
ls -la android/app/src/main/res/drawable-*/ic_notification.png
```

Si les fichiers n'existent pas :
```bash
python3 generate_notification_icon.py
```

### Étape 3 : Build Debug (pour test)

```bash
# Build APK debug
flutter build apk --debug

# Ou run directement sur un appareil connecté
flutter run
```

### Étape 4 : Build Release (pour production)

```bash
# Build APK release
flutter build apk --release

# Le fichier sera généré ici :
# build/app/outputs/flutter-apk/app-release.apk
```

### Étape 5 : Installation

#### Via Flutter (appareil connecté)
```bash
flutter install
```

#### Via ADB
```bash
# Désinstaller l'ancienne version d'abord
adb uninstall com.appariteur.app

# Installer la nouvelle version
adb install build/app/outputs/flutter-apk/app-release.apk
```

## 📱 Test des notifications

Après installation :

1. **Lancer l'app**
2. **Vérifier les logs** :
   ```bash
   flutter logs
   # ou
   adb logcat | grep -i "FCM\|firebase"
   ```

3. **Récupérer le token FCM** :
   - Chercher dans les logs : `FCM Token: ...`

4. **Tester les notifications** :
   - Suivre le guide dans `test_notification.md`

## 🔍 Vérifications importantes

### Avant le build :

- [ ] Les fichiers `ic_notification.png` existent dans tous les dossiers `drawable-*`
- [ ] `AndroidManifest.xml` contient les bonnes métadonnées FCM
- [ ] `firebase_messaging_service.dart` utilise le bon canal (`appariteur_notifications`)
- [ ] `google-services.json` est présent dans `android/app/`

### Après installation :

- [ ] L'app se lance sans erreur
- [ ] Le token FCM s'affiche dans les logs
- [ ] Le message "✓ Canal de notification personnalisé créé" apparaît
- [ ] Le message "✓ Notifications locales initialisées" apparaît

## 🐛 Troubleshooting

### Erreur : "Could not find ic_notification"

**Solution** :
```bash
python3 generate_notification_icon.py
flutter clean
flutter build apk
```

### Erreur : "MissingPluginException"

**Solution** :
```bash
flutter clean
cd android && ./gradlew clean && cd ..
flutter pub get
flutter run
```

### Les notifications ne s'affichent pas

**Vérifier** :
1. Permissions accordées dans les paramètres Android
2. Google Play Services installé (sur émulateur)
3. Connexion Internet active
4. Token FCM valide

**Réinstaller proprement** :
```bash
adb uninstall com.appariteur.app
flutter clean
flutter install
```

### L'icône de notification est un carré blanc

**Cause** : L'icône n'a pas été correctement générée ou n'est pas au bon format

**Solution** :
1. Vérifier que `assets/images/logo.png` existe
2. Régénérer les icônes :
   ```bash
   python3 generate_notification_icon.py
   ```
3. Vérifier que les fichiers ont été créés
4. Reconstruire l'app

## 📦 Build pour Store (App Bundle)

Pour publier sur Google Play Store :

```bash
# Build App Bundle (recommandé)
flutter build appbundle --release

# Le fichier sera ici :
# build/app/outputs/bundle/release/app-release.aab
```

## 🔐 Signature de l'application

Le projet est configuré avec un keystore :
- Fichier : `android/app/appariteur-keystore.jks`
- Alias : `Appariteur`
- Configuration dans : `android/app/build.gradle`

**Important** : Ne jamais commiter le keystore dans git !

## 📊 Tailles approximatives

| Type | Taille |
|------|--------|
| APK Debug | ~60-80 MB |
| APK Release | ~40-50 MB |
| App Bundle | ~35-45 MB |

## 🚀 Déploiement automatique

Le projet utilise Codemagic (voir `codemagic.yaml`). Les builds automatiques incluront automatiquement les nouvelles icônes de notification si elles sont commitées dans git.

## 📝 Checklist avant release

- [ ] Version incrémentée dans `pubspec.yaml`
- [ ] Icônes de notification générées et commitées
- [ ] Tests de notification effectués (3 états)
- [ ] Build release créé sans erreur
- [ ] APK testé sur au moins 2 appareils différents
- [ ] Notifications testées sur Android 13+ (permissions)
- [ ] Documentation mise à jour si nécessaire

## 🔄 Régénérer les icônes de notification

Si vous modifiez `assets/images/logo.png` :

```bash
# 1. Sauvegarder la nouvelle image dans assets/images/logo.png

# 2. Régénérer les icônes
python3 generate_notification_icon.py

# 3. Vérifier les résultats
ls -la android/app/src/main/res/drawable-*/ic_notification.png

# 4. Reconstruire l'app
flutter clean
flutter build apk --release

# 5. Tester
flutter install
```

## 📚 Fichiers de référence

- `NOTIFICATIONS.md` - Documentation technique complète
- `test_notification.md` - Guide de test détaillé
- `IMPLEMENTATION_SUMMARY.md` - Résumé de l'implémentation
- `generate_notification_icon.py` - Script de génération d'icônes

---

**Dernière mise à jour** : Décembre 2025


