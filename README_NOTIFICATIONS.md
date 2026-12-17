# 🔔 Notifications FCM Personnalisées - Guide Rapide

## ✅ C'est fait !

Votre application Appariteur a maintenant des notifications FCM avec votre logo personnalisé (`logo.png`) comme icône de notification.

## 🎯 Comment ça marche ?

### 📱 App en premier plan
→ Notification locale s'affiche avec votre logo

### 🔙 App en arrière-plan  
→ FCM affiche la notification avec votre logo

### ⚫ App fermée
→ FCM affiche la notification avec votre logo

**Dans tous les cas : votre logo est utilisé ! ✅**

## 🚀 Pour tester maintenant

1. **Rebuild l'app** :
   ```bash
   flutter clean && flutter run
   ```

2. **Récupérer le token FCM** dans les logs :
   ```
   FCM Token: xxxxxxxxxxxx
   ```

3. **Envoyer une notification test** depuis Firebase Console

4. **Vérifier** que l'icône est bien votre logo (en silhouette blanche)

## 📖 Documentation détaillée

- **[IMPLEMENTATION_SUMMARY.md](IMPLEMENTATION_SUMMARY.md)** - Vue d'ensemble complète
- **[NOTIFICATIONS.md](NOTIFICATIONS.md)** - Documentation technique
- **[test_notification.md](test_notification.md)** - Guide de test pas à pas
- **[BUILD_AND_DEPLOY.md](BUILD_AND_DEPLOY.md)** - Comment builder et déployer

## 🔧 Fichiers modifiés

### Code modifié :
- ✅ `android/app/src/main/AndroidManifest.xml`
- ✅ `lib/services/firebase_messaging_service.dart`  
- ✅ `lib/main.dart`

### Fichiers générés :
- ✅ `android/app/src/main/res/drawable-*/ic_notification.png` (5 fichiers)

### Scripts et documentation :
- ✅ `generate_notification_icon.py`
- ✅ Documentation complète (4 fichiers .md)

## 🎨 Changer l'icône de notification

Si vous voulez utiliser une autre image :

```bash
# 1. Remplacer le fichier
cp votre_nouveau_logo.png assets/images/logo.png

# 2. Régénérer les icônes
python3 generate_notification_icon.py

# 3. Rebuild
flutter clean && flutter build apk
```

## ⚠️ Important à savoir

- Les icônes de notification Android sont **toujours en monochrome** (silhouette blanche)
- C'est le comportement standard Android (toutes les apps fonctionnent ainsi)
- Votre logo sera reconnaissable mais en version simplifiée
- L'icône colorée reste sur l'écran d'accueil (launcher icon)

## 🧪 Test rapide

### Premier plan
```bash
# 1. Lancer l'app
flutter run

# 2. Garder l'app ouverte
# 3. Envoyer notification depuis Firebase Console
# 4. ✅ Notification s'affiche avec votre logo
```

### Arrière-plan
```bash
# 1. Mettre l'app en arrière-plan (bouton Home)
# 2. Envoyer notification
# 3. ✅ Notification s'affiche avec votre logo
```

### App fermée
```bash
# 1. Fermer complètement l'app (swipe dans les apps récentes)
# 2. Envoyer notification  
# 3. ✅ Notification s'affiche avec votre logo
```

## 📞 Support

Si quelque chose ne fonctionne pas :

1. **Consultez** `BUILD_AND_DEPLOY.md` section Troubleshooting
2. **Vérifiez** les logs : `flutter logs`
3. **Réinstallez** proprement l'app :
   ```bash
   adb uninstall com.appariteur.app
   flutter install
   ```

## 🎉 Résultat final

Vous avez maintenant :
- ✅ Un canal de notification personnalisé
- ✅ Votre logo comme icône de notification
- ✅ Des notifications en premier plan (notifications locales)
- ✅ Des notifications en arrière-plan/fermé (FCM automatique)
- ✅ Une documentation complète
- ✅ Un système facile à maintenir

**Prêt à tester ! 🚀**

---

**Questions fréquentes :**

**Q: Pourquoi mon logo est-il en blanc ?**  
R: C'est le standard Android. Les icônes de notification sont toujours en silhouette monochrome.

**Q: Comment envoyer des notifications ?**  
R: Via Firebase Console → Cloud Messaging, ou via API REST avec le token FCM.

**Q: Ça fonctionne sur iOS ?**  
R: Oui, les notifications FCM fonctionnent aussi sur iOS, mais ce guide se concentre sur la configuration Android.

**Q: Dois-je régénérer les icônes à chaque build ?**  
R: Non, seulement quand vous changez `logo.png`.

**Q: Les icônes sont-elles commitées dans git ?**  
R: Oui, les icônes générées doivent être commitées pour être incluses dans les builds.


