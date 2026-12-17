# Guide de Test des Notifications

## Prérequis
1. Application installée sur un appareil Android physique (recommandé) ou émulateur
2. Accès à la Firebase Console du projet
3. Application compilée avec les dernières modifications

## Étape 1 : Récupérer le token FCM

Lorsque vous lancez l'application, le token FCM s'affiche dans les logs :

```
flutter run
```

Cherchez dans les logs :
```
FCM Token: [VOTRE_TOKEN_ICI]
Token FCM sauvegardé: [VOTRE_TOKEN_ICI]
```

Copiez ce token pour l'étape suivante.

## Étape 2 : Tester via Firebase Console

### Test 1 : Application en PREMIER PLAN ✅

1. **Garder l'application ouverte et visible**
2. Aller sur Firebase Console → Cloud Messaging → Send your first message
3. Remplir :
   - **Notification title** : Test Premier Plan
   - **Notification text** : L'app est ouverte
4. Cliquer sur "Send test message"
5. Coller le token FCM de l'appareil
6. Cliquer sur "Test"

**Résultat attendu :**
- ✅ Notification locale s'affiche
- ✅ Icône personnalisée (logo.png) visible
- ✅ Son et vibration
- ✅ Dans les logs : "📱 Message reçu en PREMIER PLAN"
- ✅ Dans les logs : "✓ Notification locale affichée avec l'icône personnalisée"

### Test 2 : Application en ARRIÈRE-PLAN ✅

1. **Mettre l'application en arrière-plan** (bouton Home)
2. Envoyer une notification depuis Firebase Console (même procédure)
3. Remplir :
   - **Notification title** : Test Arrière-Plan
   - **Notification text** : L'app est en arrière-plan

**Résultat attendu :**
- ✅ Notification FCM s'affiche automatiquement
- ✅ Icône personnalisée (logo.png) visible
- ✅ Son et vibration
- ✅ En tapant sur la notification, l'app s'ouvre

### Test 3 : Application DÉTRUITE ✅

1. **Fermer complètement l'application** :
   - Ouvrir les apps récentes
   - Swiper l'application pour la fermer
2. Envoyer une notification depuis Firebase Console
3. Remplir :
   - **Notification title** : Test App Fermée
   - **Notification text** : L'app était fermée

**Résultat attendu :**
- ✅ Notification FCM s'affiche
- ✅ Icône personnalisée (logo.png) visible
- ✅ Son et vibration
- ✅ En tapant sur la notification, l'app se lance

## Étape 3 : Test via API (optionnel)

Si vous voulez tester depuis votre backend ou via curl :

```bash
curl -X POST https://fcm.googleapis.com/fcm/send \
  -H "Authorization: key=VOTRE_SERVER_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "notification": {
      "title": "Test API",
      "body": "Notification envoyée via API"
    },
    "data": {
      "page": "home",
      "action": "refresh"
    },
    "to": "VOTRE_TOKEN_FCM"
  }'
```

Remplacez :
- `VOTRE_SERVER_KEY` : Trouvable dans Firebase Console → Project Settings → Cloud Messaging → Server key
- `VOTRE_TOKEN_FCM` : Le token récupéré à l'étape 1

## Vérification de l'icône

Pour vérifier que l'icône personnalisée est bien utilisée :

1. **Prendre un screenshot de la notification** :
   - Sur Android, faites une capture d'écran quand la notification s'affiche
   - L'icône devrait être reconnaissable comme votre logo (en silhouette blanche)

2. **Vérifier dans les paramètres Android** :
   - Paramètres → Apps → Appariteur → Notifications
   - Vous devriez voir le canal "Appariteur Notifications"

## Problèmes courants

### ❌ L'icône est un carré blanc générique
**Cause** : Les fichiers `ic_notification.png` n'ont pas été générés correctement

**Solution** :
```bash
python3 generate_notification_icon.py
flutter clean
flutter build apk
```

### ❌ Pas de notification en premier plan
**Cause** : Le service FCM n'est pas initialisé ou erreur dans le handler

**Solution** :
- Vérifier les logs pour les erreurs
- S'assurer que `FirebaseMessagingService().initialize()` est appelé dans `main.dart`

### ❌ Pas de notification en arrière-plan
**Cause** : Permissions non accordées ou canal mal configuré

**Solution** :
- Vérifier les permissions dans Paramètres Android
- Désinstaller et réinstaller l'app pour recréer le canal

### ❌ Erreur "MissingPluginException"
**Cause** : Les plugins Flutter ne sont pas correctement enregistrés

**Solution** :
```bash
flutter clean
cd android && ./gradlew clean && cd ..
flutter pub get
flutter run
```

## Checklist finale

Avant de considérer que tout fonctionne :

- [ ] Token FCM récupéré et affiché dans les logs
- [ ] Notification s'affiche quand app en premier plan
- [ ] Notification s'affiche quand app en arrière-plan
- [ ] Notification s'affiche quand app est fermée
- [ ] Icône personnalisée visible dans tous les cas
- [ ] Son et vibration fonctionnent
- [ ] Taper sur la notification ouvre l'app
- [ ] Canal "Appariteur Notifications" visible dans les paramètres Android

## Logs utiles

Pour un debugging plus facile, utilisez :

```bash
flutter run --verbose
```

Ou pour voir uniquement les logs de l'app :

```bash
adb logcat | grep -i "flutter\|firebase\|fcm"
```

## Notes importantes

1. **Émulateur vs Appareil physique** :
   - Les notifications fonctionnent mieux sur un appareil physique
   - L'émulateur nécessite Google Play Services installé

2. **Build Release** :
   - Pour tester en conditions réelles, faites un build release :
     ```bash
     flutter build apk --release
     adb install build/app/outputs/flutter-apk/app-release.apk
     ```

3. **Icône de notification** :
   - Sur Android, les icônes de notification sont toujours affichées en monochrome (blanc)
   - Le système applique une teinte selon le thème de l'appareil
   - Votre logo sera donc visible en silhouette blanche

Bon test ! 🚀


