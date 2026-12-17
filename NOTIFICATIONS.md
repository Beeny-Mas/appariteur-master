# Configuration des Notifications FCM - Appariteur

## Vue d'ensemble

Cette application utilise Firebase Cloud Messaging (FCM) avec un canal de notification personnalisé utilisant l'icône `logo.png` comme icône de notification.

## Comportement des notifications

### 📱 Application en PREMIER PLAN
Lorsque l'application est ouverte et active :
- La notification FCM est interceptée par le handler `FirebaseMessaging.onMessage`
- Une **notification locale** est affichée avec les caractéristiques suivantes :
  - Icône : `@drawable/ic_notification` (générée depuis `assets/images/logo.png`)
  - Canal : `appariteur_notifications`
  - Importance : Haute
  - Son et vibration activés

### 🔙 Application en ARRIÈRE-PLAN ou DÉTRUITE
Lorsque l'application est en arrière-plan ou fermée :
- FCM affiche automatiquement la notification
- Utilise le canal personnalisé `appariteur_notifications` défini dans `AndroidManifest.xml`
- Icône définie dans les métadonnées FCM : `@drawable/ic_notification`
- Le handler `firebaseMessagingBackgroundHandler` est appelé pour traiter les données

## Structure des fichiers

### Android
```
android/app/src/main/
├── AndroidManifest.xml                 # Configuration FCM et canal par défaut
└── res/
    ├── drawable-mdpi/ic_notification.png
    ├── drawable-hdpi/ic_notification.png
    ├── drawable-xhdpi/ic_notification.png
    ├── drawable-xxhdpi/ic_notification.png
    └── drawable-xxxhdpi/ic_notification.png
```

### Flutter
```
lib/
├── main.dart                           # Initialisation de base
└── services/
    └── firebase_messaging_service.dart # Service principal FCM
```

## Configuration AndroidManifest.xml

```xml
<!-- Canal par défaut pour FCM (arrière-plan/détruit) -->
<meta-data
    android:name="com.google.firebase.messaging.default_notification_channel_id"
    android:value="appariteur_notifications" />

<!-- Icône par défaut pour FCM -->
<meta-data
    android:name="com.google.firebase.messaging.default_notification_icon"
    android:resource="@drawable/ic_notification" />
```

## Canal de notification

**ID :** `appariteur_notifications`  
**Nom :** Appariteur Notifications  
**Description :** Notifications de l'application Appariteur  
**Importance :** Haute  
**Caractéristiques :**
- ✅ Son activé
- ✅ Vibration activée
- ✅ Badge activé
- ✅ Affichage dans la barre de notification

## Génération de l'icône de notification

L'icône de notification est générée à partir de `assets/images/logo.png` via le script Python :

```bash
python3 generate_notification_icon.py
```

### Notes importantes sur l'icône
- Les icônes de notification Android doivent être en **silhouette blanche** avec transparence alpha
- Le script convertit automatiquement votre logo en format approprié
- Tailles générées : mdpi (24px), hdpi (36px), xhdpi (48px), xxhdpi (72px), xxxhdpi (96px)

## Test des notifications

### 1. Tester en premier plan
1. Ouvrir l'application
2. Envoyer une notification FCM depuis Firebase Console ou votre backend
3. Vérifier qu'une notification locale s'affiche avec l'icône personnalisée

### 2. Tester en arrière-plan
1. Mettre l'application en arrière-plan (bouton Home)
2. Envoyer une notification FCM
3. Vérifier que la notification s'affiche avec l'icône personnalisée

### 3. Tester quand l'app est détruite
1. Fermer complètement l'application (swipe depuis les apps récentes)
2. Envoyer une notification FCM
3. Vérifier que la notification s'affiche avec l'icône personnalisée

## Format du message FCM

Pour que les notifications s'affichent correctement dans tous les états, utilisez ce format :

```json
{
  "notification": {
    "title": "Titre de la notification",
    "body": "Corps du message"
  },
  "data": {
    "key1": "value1",
    "key2": "value2"
  },
  "to": "TOKEN_FCM_DE_L_APPAREIL"
}
```

## Personnalisation

### Modifier l'icône de notification
1. Remplacer `assets/images/logo.png` par votre nouvelle image
2. Exécuter `python3 generate_notification_icon.py`
3. Reconstruire l'application

### Modifier le canal de notification
Éditer `lib/services/firebase_messaging_service.dart` :

```dart
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'votre_canal_id',
  'Nom du canal',
  description: 'Description du canal',
  importance: Importance.high,
  // ... autres propriétés
);
```

**Important :** Si vous changez l'ID du canal, mettez également à jour `AndroidManifest.xml`.

## Troubleshooting

### La notification n'affiche pas l'icône personnalisée
1. Vérifier que les fichiers `ic_notification.png` existent dans tous les dossiers `drawable-*`
2. Nettoyer et reconstruire l'application :
   ```bash
   cd android
   ./gradlew clean
   cd ..
   flutter clean
   flutter build apk
   ```

### Les notifications ne s'affichent pas en arrière-plan
1. Vérifier que les permissions sont accordées dans les paramètres de l'appareil
2. Vérifier que le canal de notification est créé (voir logs)
3. Vérifier que `AndroidManifest.xml` contient les bonnes métadonnées FCM

### Les notifications ne s'affichent pas en premier plan
1. Vérifier les logs pour voir si `_handleForegroundMessage` est appelé
2. Vérifier que le service FCM est bien initialisé dans `main.dart`

## Références

- [Firebase Cloud Messaging Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/client)
- [Flutter Local Notifications](https://pub.dev/packages/flutter_local_notifications)
- [Android Notification Channels](https://developer.android.com/develop/ui/views/notifications/channels)


