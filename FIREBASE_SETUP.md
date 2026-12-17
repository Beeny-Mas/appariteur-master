# Configuration Firebase pour Appariteur

## Fichiers de configuration requis

### Android - google-services.json

Le fichier `android/app/google-services.json` actuellement présent est un **placeholder**. Vous devez le remplacer par le vrai fichier de votre projet Firebase.

#### Comment obtenir le fichier google-services.json :

1. Allez sur [Firebase Console](https://console.firebase.google.com)
2. Sélectionnez votre projet Firebase
3. Cliquez sur l'icône ⚙️ (Paramètres du projet)
4. Allez dans l'onglet **Général**
5. Faites défiler jusqu'à la section **Vos applications**
6. Sélectionnez votre application Android (package: `com.appariteur.app`)
   - Si l'application n'existe pas, cliquez sur **Ajouter une application** > **Android**
   - Entrez le nom du package: `com.appariteur.app`
   - Suivez les étapes
7. Téléchargez le fichier `google-services.json`
8. Remplacez le fichier dans `android/app/google-services.json`

### iOS - GoogleService-Info.plist

Le fichier `GoogleService-Info.plist` est déjà présent à la racine du projet. Assurez-vous qu'il correspond à votre projet Firebase :

1. Allez sur [Firebase Console](https://console.firebase.google.com)
2. Sélectionnez votre projet Firebase
3. Cliquez sur l'icône ⚙️ (Paramètres du projet)
4. Allez dans l'onglet **Général**
5. Faites défiler jusqu'à la section **Vos applications**
6. Sélectionnez votre application iOS
   - Si l'application n'existe pas, cliquez sur **Ajouter une application** > **iOS**
   - Entrez le Bundle ID de votre app iOS
   - Suivez les étapes
7. Téléchargez le fichier `GoogleService-Info.plist`
8. Remplacez le fichier existant si nécessaire

## Configuration APNs (Apple Push Notification service) pour iOS

Pour que les notifications push fonctionnent sur iOS, vous devez configurer les APNs :

1. **Créer une clé APNs dans votre compte développeur Apple** :
   - Allez sur [Apple Developer](https://developer.apple.com/account)
   - Accédez à **Certificates, Identifiers & Profiles**
   - Cliquez sur **Keys** dans le menu de gauche
   - Cliquez sur le bouton **+** pour créer une nouvelle clé
   - Donnez un nom à la clé (ex: "Appariteur APNs Key")
   - Cochez **Apple Push Notifications service (APNs)**
   - Cliquez sur **Continue** puis **Register**
   - **Téléchargez la clé** (.p8 file) - vous ne pourrez la télécharger qu'une seule fois !
   - Notez le **Key ID** et le **Team ID**

2. **Uploader la clé APNs dans Firebase** :
   - Retournez sur [Firebase Console](https://console.firebase.google.com)
   - Sélectionnez votre projet
   - Allez dans **Paramètres du projet** > **Cloud Messaging**
   - Dans la section **APNs Authentication Key**, cliquez sur **Upload**
   - Uploadez le fichier .p8
   - Entrez le **Key ID** et le **Team ID**
   - Cliquez sur **Upload**

## Activer Firebase Cloud Messaging

1. Dans la [Firebase Console](https://console.firebase.google.com)
2. Sélectionnez votre projet
3. Dans le menu de gauche, cliquez sur **Messaging** (sous Engage)
4. Firebase Cloud Messaging est maintenant activé pour votre projet

## Tester les notifications

Une fois la configuration terminée, vous pouvez tester les notifications :

1. Lancez l'application : `flutter run`
2. Récupérez le token FCM dans les logs (recherchez "FCM Token:")
3. Allez dans Firebase Console > Cloud Messaging
4. Cliquez sur **Send test message**
5. Collez le token FCM
6. Cliquez sur **Test**

## Vérification de la configuration

✅ **Android** :
- [ ] Fichier `google-services.json` téléchargé et placé dans `android/app/`
- [ ] Package name correspond : `com.appariteur.app`

✅ **iOS** :
- [ ] Fichier `GoogleService-Info.plist` vérifié/mis à jour
- [ ] Clé APNs créée dans Apple Developer
- [ ] Clé APNs uploadée dans Firebase Console
- [ ] Bundle ID correspond à celui configuré dans Firebase

✅ **Firebase Console** :
- [ ] Projet Firebase créé
- [ ] Application Android ajoutée
- [ ] Application iOS ajoutée
- [ ] Cloud Messaging activé
