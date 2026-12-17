

import 'dart:convert';


import 'dart:io' as io;

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_http.dart';
import '../util/app_log.dart';
import '../models/contrat.dart';
import '../models/dashboard.dart';
import '../models/disponibilites.dart';
import '../models/fichepaie.dart';
import '../models/missionuser.dart';
import '../models/planning.dart';
import '../models/user.dart';
import '../models/userdoc.dart';
import '../models/userinfo.dart';
import '../models/pv.dart';
import '../models/chat.dart';


class AuthApi {
  static UserData? _loggedUserData;
  static String? tokenVar;

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<bool> isUserAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isAdmin') ?? false;
  }
  static Future<UserData?> login(String email, String password) async {
    AppLog.info('AUTH', 'Tentative de connexion pour $email');
    try {
      const url = 'https://appariteur.com/api/users/login.php';
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'emailUser': email, 'passwordUser': password}),
      );

      // Le corps de login contient le jeton : il est journalise par ApiHttp,
      // qui masque les champs sensibles. On ne le reaffiche donc pas ici.
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          AppLog.success('AUTH', 'Connexion acceptee, session ouverte.');
          final userData = data['data'];
          tokenVar = data['token'];
          SharedPreferences prefs = await SharedPreferences.getInstance();
          if (tokenVar != null) {
            prefs.setString('token', tokenVar!);
          }
          if (userData['user_id'] != null) {
            prefs.setString('userId', userData['user_id'].toString());
          }
          if (userData['appariteur_id'] != null) {
            prefs.setString('appariteurId', userData['appariteur_id'].toString());
          }

          // Gérer les autres champs
          userData.forEach((key, value) {
            if (value != null && key != 'user_id' && key != 'appariteur_id' && key != 'token') {
              prefs.setString(key, value.toString());
            }
          });

          return UserData(
            userId: userData['user_id'] != null ? int.tryParse(userData['user_id'].toString()) : null,
            appariteurId: userData['appariteur_id'] != null ? int.tryParse(userData['appariteur_id'].toString()) : null,
            name: userData['name'] ?? '',
            email: userData['email'] ?? '',
            tel: userData['tel'] ?? '',
            sexe: userData['sexe'] ?? '',
            image: userData['image'] ?? '',
            adresse: userData['adresse'] ?? '',
            datenais: userData['datenais'] ?? '',
            lieunais: userData['lieunais'] ?? '',
            rue: userData['rue'] ?? '',
            codepostal: userData['codepostal'] ?? '',
            ville: userData['ville'] ?? '',
            pays: userData['pays'] ?? '',
            niveau: userData['niveau'] ?? '',
            user: userData['user'] ?? '',
            token: prefs.getString('token'),
          );
        }
        AppLog.error('AUTH',
            'Connexion refusee : ${data['message'] ?? data['error'] ?? 'raison inconnue'}');
      } else {
        AppLog.error('AUTH', 'Connexion refusee (HTTP ${response.statusCode}).');
      }
    } catch (e) {
      AppLog.error('AUTH', 'Erreur de connexion a l\'API : $e');
    }
    return null;
  }

  static Future<bool> deleteAccount() async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return false;
    }

    const url = 'https://appariteur.com/api/users/deleteuser.php';

    try {
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData['success'] == true) {
          print('Account deactivated successfully');
          return true;
        } else {
          print('Failed to deactivate account: ${responseData['message']}');
        }
      } else {
        print('Failed to deactivate account. Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error deactivating account: $e');
    }

    return false;
  }

  static Future<UserData?> getLocalUserData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? userIdStr = prefs.getString('userId');
    if (userIdStr == null) return null; // Si l'utilisateur n'est pas connecté

    return UserData(
      userId: int.tryParse(userIdStr),
      appariteurId: int.tryParse(prefs.getString('appariteurId') ?? ''),
      name: prefs.getString('name') ?? '',
      nom: prefs.getString('nom'),
      prenom: prefs.getString('prenom'),
      email: prefs.getString('email') ?? '',
      tel: prefs.getString('tel') ?? '',
      sexe: prefs.getString('sexe') ?? '',
      image: prefs.getString('image') ?? '',
      adresse: prefs.getString('adresse') ?? '',
      datenais: prefs.getString('datenais') ?? '',
      lieunais: prefs.getString('lieunais') ?? '',
      rue: prefs.getString('rue') ?? '',
      codepostal: prefs.getString('codepostal') ?? '',
      ville: prefs.getString('ville') ?? '',
      pays: prefs.getString('pays') ?? '',
      niveau: prefs.getString('niveau') ?? '',
      user:prefs.getString('user') ?? '',

    );
  }
  static Future<UserData?> getOnlineUserData() async {

    final token = await getToken();
    if (token == null) return null;

    const url = 'https://appariteur.com/api/users/profile.php';
    try {
      final response = await ApiHttp.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          final userData = data['data'];
          print('getOnlineUserData: image field = ${userData['image']}');
          print('getOnlineUserData: photo_url field = ${userData['photo_url']}');
          // Mettre à jour les SharedPreferences ici
          SharedPreferences prefs = await SharedPreferences.getInstance();
          userData.forEach((key, value) {
            if (value != null) {
              prefs.setString(key, value.toString());
            }
          });

          // S'assurer que le champ image est bien mappé (le serveur peut utiliser 'image' ou 'photo_url')
          final imageValue = userData['image'] ?? userData['photo_url'];
          if (imageValue != null && imageValue.toString().isNotEmpty) {
            prefs.setString('image', imageValue.toString());
            print('getOnlineUserData: Saved image to prefs: $imageValue');
          }

          return UserData.fromJson(userData);
        }
      }
    } catch (e) {
      print('Erreur lors de la récupération des données de l\'utilisateur : $e');
    }
    return null;
  }
  static Future<bool?> updateProfile(UserData userData, io.File? imageFile) async {
    print("API updateProfile: Début de l'appel API");
    final token = await getToken();
    if (token == null || userData.userId == null) {
      print('Error: Token or userId is null');
      return null;
    }
    const url = 'https://appariteur.com/api/users/profile.php';

    try {
      var request = http.MultipartRequest('POST', Uri.parse(url))
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['user_id'] = userData.userId.toString()
        ..fields['appariteur_id'] = userData.appariteurId?.toString() ?? ''
        ..fields['name'] = userData.name ?? ''
        ..fields['email'] = userData.email ?? ''
        ..fields['tel'] = userData.tel ?? ''
        ..fields['sexe'] = userData.sexe ?? ''
        ..fields['adresse'] = userData.adresse ?? ''
        ..fields['datenais'] = userData.datenais ?? ''
        ..fields['lieunais'] = userData.lieunais ?? ''
        ..fields['codepostal'] = userData.codepostal ?? ''
        ..fields['pays'] = userData.pays ?? '';

      // Nom et prenom separes, comme sur l'espace web. Envoyes seulement s'ils
      // sont renseignes, pour ne jamais effacer ceux du serveur.
      if ((userData.nom ?? '').trim().isNotEmpty) {
        request.fields['nom'] = userData.nom!.trim();
      }
      if ((userData.prenom ?? '').trim().isNotEmpty) {
        request.fields['prenom'] = userData.prenom!.trim();
      }

      if (imageFile != null && await imageFile.exists()) {
        final ext = imageFile.path.split('.').last.toLowerCase();
        final mimeType = _imageMimeType(ext);
        print('updateProfile: Attaching image file: ${imageFile.path} (mime: $mimeType)');
        request.files.add(await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
          contentType: _parseMediaType(mimeType),
        ));
      } else {
        print('Image file does not exist or is not selected');
      }

      var response = await ApiHttp.sendStreamed(request);
      final responseBody = await response.stream.bytesToString();
      print('updateProfile Response body: $responseBody');

      if (response.statusCode == 200) {
        final responseData = json.decode(responseBody);
        if (responseData['success'] == true) {
          print('Profile updated successfully!');
          _saveImageFromResponse(responseData);
          await getOnlineUserData();
          return true;
        } else {
          print('Server response: ${responseData['message'] ?? 'No specific error message.'}');
        }
      } else {
        print('Failed to update profile, status code: ${response.statusCode}');
      }
      return false;
    } catch (e) {
      print('Error updating profile: $e');
      return false;
    }
  }

  /// Enregistre le nouveau nom d'image renvoyé par l'API dans les préférences.
  static Future<void> _saveImageFromResponse(Map<String, dynamic> responseData) async {
    final newImage = responseData['data']?['image']
        ?? responseData['data']?['photo_url']
        ?? responseData['image']
        ?? responseData['photo_url'];
    if (newImage != null && newImage.toString().trim().isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('image', newImage.toString().trim());
      print('Profile: local image updated to: ${newImage.toString().trim()}');
    }
  }

  /// Upload uniquement la photo de profil (sans toucher aux champs texte).
  /// Endpoint confirmé : POST multipart sur profile.php avec token + user_id + fichier "image".
  static Future<bool> uploadProfilePhoto(io.File imageFile) async {
    final token = await getToken();
    if (token == null) {
      print('uploadProfilePhoto: Token is null');
      return false;
    }
    final user = await getLocalUserData();
    final userId = user?.userId;
    if (userId == null) {
      print('uploadProfilePhoto: userId is null');
      return false;
    }

    const url = 'https://appariteur.com/api/users/profile.php';

    try {
      final ext = imageFile.path.split('.').last.toLowerCase();
      final mimeType = _imageMimeType(ext);

      var request = http.MultipartRequest('POST', Uri.parse(url))
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['user_id'] = userId.toString();

      print('uploadProfilePhoto: Sending image ${imageFile.path} (mime: $mimeType, user_id: $userId)');
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: _parseMediaType(mimeType),
      ));

      var response = await ApiHttp.sendStreamed(request);
      final responseBody = await response.stream.bytesToString();
      print('uploadProfilePhoto Response status: ${response.statusCode}');
      print('uploadProfilePhoto Response body: $responseBody');

      if (response.statusCode == 200) {
        final responseData = json.decode(responseBody);
        if (responseData['success'] == true) {
          print('uploadProfilePhoto: Photo uploaded successfully!');
          await _saveImageFromResponse(responseData);
          await getOnlineUserData();
          return true;
        } else {
          print('uploadProfilePhoto error: ${responseData['message'] ?? 'Unknown'}');
        }
      } else {
        print('uploadProfilePhoto: HTTP ${response.statusCode}');
      }
      return false;
    } catch (e) {
      print('uploadProfilePhoto exception: $e');
      return false;
    }
  }

  /// Helper: MIME type from file extension.
  static String _imageMimeType(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'application/octet-stream';
    }
  }

  /// Parse a MIME string into a MediaType compatible with http.MultipartFile.
  static MediaType _parseMediaType(String mimeType) {
    final parts = mimeType.split('/');
    return MediaType(parts[0], parts.length > 1 ? parts[1] : 'octet-stream');
  }
  static Future<bool> resetPassword(String email) async {
    try {
      const url = 'https://appariteur.com/api/users/passwordreset.php';
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'emailUser': email}),
      );

      if (response.statusCode ==  200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          print('Le code de réinitialisation a été envoyé à l\'adresse email $email.');
          return true;
        } else {
          print('Erreur lors de la réinitialisation du mot de passe : ${data['error'] ?? 'Aucun message d\'erreur spécifique.'}');
        }
      } else {
        print('Erreur lors de la réinitialisation du mot de passe, code de statut : ${response.statusCode}');
      }
    } catch (e) {
      print('Erreur lors de la réinitialisation du mot de passe : $e');
    }
    return false;
  }

  static Future<UserInfo?> InfoUser() async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return null;
    }
    const url = 'https://appariteur.com/api/users/infos_g.php';

    try {
      final response = await ApiHttp.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      // Convertir la réponse en string
      String responseBody = response.body;

      // Nettoyer la réponse des caractères numériques au début
      responseBody = responseBody.replaceFirst(RegExp(r'^\d+'), '');

      // Vérifier si la chaîne commence maintenant par {
      if (!responseBody.trim().startsWith('{')) {
        print('Erreur: La réponse ne commence pas par { après nettoyage');
        return null;
      }

      // Parser le JSON nettoyé
      final Map<String, dynamic> responseData = jsonDecode(responseBody);

      // Vérifier si la réponse est un succès
      if (responseData['success'] != true) {
        print('Erreur: La réponse indique un échec');
        return null;
      }

      final Map<String, dynamic> userData = responseData['data'];

      // Créer l'objet UserInfo avec les données
      final UserInfo userInfo = UserInfo(
        heureWeek: userData['heure_week'],
        heureMonth: userData['heure_month'],
        heureYear: userData['heure_year'],
        effeMis: userData['effe_mis'],
      );

      print('Données utilisateur récupérées avec succès: $userInfo');
      return userInfo;

    } catch (e) {
      print('Erreur lors du traitement des données: $e');
      return null;
    }
  }

  static Future<bool?> uploadDocument(io.File? documentFile, String docType) async {
    final token = await getToken(); // Implement this method to get the current user's token
    if (token == null) {
      print('Error: Token is null');
      return null;
    }
    const url = 'https://appariteur.com/api/users/document.php';

    try {
      var request = http.MultipartRequest('POST', Uri.parse(url))
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['doc_type'] = docType;

      if (documentFile != null && await documentFile.exists()) {
        request.files.add(await http.MultipartFile.fromPath('fileDoc', documentFile.path));
      } else {
        print('Document file does not exist or is not selected');
        return null;
      }

      var response = await ApiHttp.sendStreamed(request);
      final responseBody = await response.stream.bytesToString();
      print('Response body: $responseBody');

      if (response.statusCode == 200) {
        final responseData = json.decode(responseBody);
        if (responseData['success']) {
          print('Document uploaded successfully!');
          return true;
        } else {
          print('Server response: ${responseData['message'] ?? 'No specific error message.'}');
        }
      } else {
        print('Failed to upload document, status code: ${response.statusCode}');
      }
      return false;
    } catch (e) {
      print('Error uploading document: $e');
      return false;
    }
  }

  static Future<DocumentResponse?> getUserDocuments() async {
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return null;
      }
      final response = await ApiHttp.get(
        Uri.parse('https://appariteur.com/api/users/document.php'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        return DocumentResponse.fromJson(decodedData);
      }
    } catch (e) {
      print('Erreur lors de la récupération des documents : $e');
    }

    return null;
  }


  static Future<MissionEffUserResult?> getMissionsEffectuees(String dateStart, String dateEnd) async {
    const endpoint = 'https://appariteur.com/api/users/missioneffectuee.php';
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return null;
      }

      final queryParameters = {
        'date_start': dateStart,
        'date_end': dateEnd,
      };

      final uri = Uri.parse(endpoint).replace(queryParameters: queryParameters);

      final response = await ApiHttp.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // L'API renvoie un format "plat" ({success, data, total_heure}).
        // On garde une compatibilité avec l'ancien format enveloppé dans "result".
        final result = data['result'];
        final success = (result?['success'] ?? data['success']) == true;
        if (success) {
          final list = result?['data'] ?? data['data'] ?? [];
          List<Mission> missions = [];
          for (var missionData in list) {
            missions.add(Mission.fromJson(missionData));
          }
          String? totalHours = result?['total_heure'] ?? data['total_heure'];
          return MissionEffUserResult(missions: missions, totalHours: totalHours);
        } else {
          print("API returned success false. Body: ${response.body}");
        }
      } else {
        print("Failed to load missions. Status code: ${response.statusCode}");
      }
    } catch (e) {
      print('Error fetching mission data: $e');
    }
    return null;
  }

  static Future<DashboardData?> getDashboardData() async {
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return null;
      }

      final userData = await getLocalUserData();
      final userId = userData?.userId;
      if (userId == null) {
        print('Error: userId is null');
        return null;
      }

      final url = 'https://appariteur.com/api/users/getdashboarddata.php?user_id=$userId';

      final response = await ApiHttp.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['success'] == true) {
          return DashboardData.fromJson(decoded);
        } else {
          print("Dashboard: success != true. Body: ${response.body}");
        }
      } else {
        print("Failed to load dashboard data. Status code: ${response.statusCode}");
      }
    } catch (e) {
      print('Error fetching dashboard data: $e');
    }
    return null;
  }

  static Future<List<FichePaie>?> getFichesPaie() async {
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return null;
      }
      const url = 'https://appariteur.com/api/users/fichepaie.php';
      final response = await ApiHttp.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        var fichesPaieData = json.decode(utf8.decode(response.bodyBytes));

        if (fichesPaieData['success'] == true) {
          final List<dynamic> fichesPaieInfo = fichesPaieData['data'];

          if (fichesPaieInfo.isEmpty) {
            // Aucune fiche de paie à afficher
            return null;
          }

          final List<FichePaie> fichesPaieList = fichesPaieInfo.map((ficheData) {
            return FichePaie.fromJson(ficheData);
          }).toList();

          print(fichesPaieList); // Vous pouvez imprimer les fichesPaieList ici si nécessaire
          return fichesPaieList;
        }
      } else {
        print('Erreur HTTP lors de la récupération des fiches de paie. Code: ${response.statusCode}');
      }
    } catch (e) {
      print('Erreur lors de la connexion à l\'API pour les fiches de paie : $e');
    }

    return null; // Gérer les erreurs comme vous le souhaitez
  }
  static Future<bool> signUp(UserData userData) async {
    try {
      const url = 'https://appariteur.com/api/users/register.php';
      // Meme corps que l'ecran d'inscription : UserData.toApiJson() couvre
      // tous les champs attendus par l'endpoint (nomUser, prenomUser,
      // telUser en objet, adresseAp, codepostalAp, villeAp...).
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(userData.toApiJson()),
      );

      // L'endpoint repond 201 Created en cas de succes.
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['success'] == true) {
          AppLog.success('INSCRIPTION', 'Compte cree.');
          return true;
        }
        AppLog.error('INSCRIPTION',
            'Refus : ${data['message'] ?? 'Aucun message d\'erreur specifique.'}');
      } else {
        AppLog.error('INSCRIPTION',
            'Echec HTTP ${response.statusCode} : ${response.body}');
      }
    } catch (e) {
      AppLog.error('INSCRIPTION', 'Erreur reseau : $e');
    }
    return false;
  }


  static Future<List<Planning>?> getPlanningData() async {
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return null;
      }

      const url = 'https://appariteur.com/api/users/planning.php';
      final response = await ApiHttp.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        List<dynamic> planningData = [];

        if (decodedData is Map<String, dynamic>) {
          if (decodedData['success'] == true) {
            planningData = decodedData['data'] ?? [];
          } else {
            print('Planning data success is false: ${response.body}');
            return null;
          }
        } else if (decodedData is List<dynamic>) {
          planningData = decodedData;
        }

        if (planningData.isNotEmpty) {
          final List<Planning> eventsList = planningData.map((eventData) {
            return Planning.fromJson(eventData);
          }).toList();
          print(eventsList);
          return eventsList;
        } else {
          print('Planning data is empty');
          return <Planning>[];
        }
      } else {
        print('Failed to fetch planning data. Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching planning data: $e');
    }

    return null;
  }

  /// État d'acceptation d'une mission, lu sur `mission.php`.
  ///
  /// La liste `planning.php` renvoie `accept_statut` à null même après une
  /// acceptation ; l'écran des missions confiées s'appuie donc sur cet appel
  /// pour ne pas réafficher une mission déjà traitée après un redémarrage.
  ///
  /// Renvoie la valeur brute ("accepted", "refused", "" si non décidée) ou
  /// null si l'appel a échoué — l'appelant ne doit alors rien conclure.
  static Future<String?> getMissionAcceptStatut(String missionId) async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return null;
    }
    final uri = Uri.parse('https://appariteur.com/api/users/mission.php')
        .replace(queryParameters: {'mission_id': missionId});
    try {
      final response = await ApiHttp.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map || decoded['success'] != true) return null;
      final data = decoded['data'];
      if (data is! Map) return null;
      final accept = data['accept_statut'];
      return accept == null ? '' : accept.toString().trim();
    } catch (e) {
      print('Error fetching mission accept_statut: $e');
      return null;
    }
  }

  static Future<bool> updatePlanning(Planning planning, String salle, String heureDebut, String heureFin) async {
    final token = await getToken();
    if (token == null) {
      print('Token is null');
      return false;
    }

    const url = 'https://appariteur.com/api/users/planning.php';
    Map<String, dynamic> requestBody = {

      'updates':
      {
        'name_etabli': planning.nameEtabli,
        'salle': salle,
        'date_pres': planning.datePres,
        'heure_debut': heureDebut,
        'heure_fin': heureFin
      }


    };

    String jsonBody = jsonEncode(requestBody);
    print('Sending update object: $jsonBody');

    try {
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonBody,
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        var responseData = jsonDecode(response.body);
        print('Response data: $responseData');
        return responseData['success'];
      } else {
        print('Failed to update planning: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Error updating planning: $e');
      return false;
    }
  }



  static Future<List<Contrat>?> getContrats() async {
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return null;
      }

      const url = 'https://appariteur.com/api/users/contrat.php';
      final response = await ApiHttp.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        var contratsData = json.decode(utf8.decode(response.bodyBytes));

        if (contratsData['success'] == true) {
          final raw = contratsData['data'];
          if (raw is! List) return <Contrat>[];

          // Contrat.fromJson normalise les types : le backend renvoie certains
          // champs en nombre, un cast direct en String faisait tout echouer.
          final List<Contrat> contratsList = raw
              .whereType<Map>()
              .map((e) => Contrat.fromJson(Map<String, dynamic>.from(e)))
              .toList();

          return contratsList;
        }
        print('contrat.php: ${contratsData['message'] ?? response.body}');
      } else {
        print('Erreur HTTP lors de la récupération des contrats. Code: ${response.statusCode}');
      }
    } catch (e) {
      print('Erreur lors de la connexion à l\'API pour les contrats : $e');
    }

    return null; // Gérer les erreurs comme vous le souhaitez
  }

  /// Enregistre les disponibilites, avec un appel par mois concerne.
  ///
  /// Le serveur attend le mois entier :
  /// { "annee": 2026, "mois": 9, "jours": { "2026-09-02": { "matin": true, "soir": false } } }
  /// L'ancien format { "updates": [...] } provoque desormais une erreur 500.
  static Future<bool> sendDisponibilites(
      List<Disponibilite> disponibilites) async {
    if (disponibilites.isEmpty) return true;
    final token = await getToken();
    if (token == null) {
      AppLog.error('DISPO', 'Enregistrement impossible : aucun jeton en cache.');
      return false;
    }

    // Regroupement par "yyyy-MM" : un POST par mois.
    final parMois = <String, List<Disponibilite>>{};
    for (final d in disponibilites) {
      if (d.date.length < 7) continue;
      parMois.putIfAbsent(d.date.substring(0, 7), () => []).add(d);
    }
    AppLog.info('DISPO',
        'Enregistrement de ${disponibilites.length} jour(s) sur ${parMois.length} mois.');

    for (final entry in parMois.entries) {
      final annee = int.tryParse(entry.key.substring(0, 4));
      final mois = int.tryParse(entry.key.substring(5, 7));
      if (annee == null || mois == null) {
        AppLog.error('DISPO', 'Mois illisible dans une date : ${entry.key}');
        return false;
      }

      final jours = <String, dynamic>{};
      for (final d in entry.value) {
        jours[d.date] = {
          'matin': d.hasMatin,
          'soir': d.hasSoir,
          // Horaires envoyes en plus des deux drapeaux : le serveur les ignore
          // s'il ne gere que matin/soir.
          'heure_debutMatin': d.heureDebutMatin,
          'heure_finMatin': d.heureFinMatin,
          'heure_debutSoir': d.heureDebutSoir,
          'heure_finSoir': d.heureFinSoir,
        };
      }
      AppLog.info('DISPO',
          'Envoi ${annee}-${mois.toString().padLeft(2, '0')} : ${jours.length} jour(s) '
          '${entry.value.map((d) => '${d.date}=${d.hasMatin ? "M" : "-"}${d.hasSoir ? "S" : "-"}').join(", ")}');

      if (!await _postDisponibilitesMois(token, annee, mois, jours)) {
        return false;
      }
    }
    return true;
  }

  static Future<bool> _postDisponibilitesMois(
      String token, int annee, int mois, Map<String, dynamic> jours) async {
    const url = 'https://appariteur.com/api/users/disponibilites.php';
    try {
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'annee': annee, 'mois': mois, 'jours': jours}),
      );

      if (response.statusCode != 200) {
        AppLog.error('DISPO',
            'Echec de l\'enregistrement ($annee-$mois) : HTTP ${response.statusCode} - ${response.body}');
        return false;
      }

      final raw = utf8.decode(response.bodyBytes).trim();
      // Un corps vide vaut acceptation : le serveur ne renvoie pas toujours
      // de JSON sur ce POST.
      if (raw.isEmpty) {
        AppLog.warning('DISPO',
            'Reponse 200 sans corps pour $annee-$mois : le serveur ne confirme pas l\'ecriture. Une relecture verifiera si les journees ont ete gardees.');
        return true;
      }
      final responseData = jsonDecode(raw);
      if (responseData is! Map) {
        AppLog.warning('DISPO',
            'Reponse inattendue pour $annee-$mois : ${raw.substring(0, raw.length > 200 ? 200 : raw.length)}');
        return true;
      }
      if (responseData['success'] == false || responseData['error'] != null) {
        AppLog.error('DISPO',
            'Le serveur refuse l\'enregistrement ($annee-$mois) : ${responseData['message'] ?? responseData['error'] ?? responseData}');
        return false;
      }
      AppLog.success('DISPO', 'Le serveur confirme l\'enregistrement de $annee-$mois.');
      return true;
    } catch (e) {
      AppLog.error('DISPO', 'Erreur reseau a l\'enregistrement ($annee-$mois) : $e');
      return false;
    }
  }

  static Future<bool> acceptMission(String missionId) =>
      _setMissionDecision(missionId, 'accept');

  /// Annuler / refuser une mission (soft delete) — POST planning.php, action=cancel.
  static Future<bool> cancelMission(String missionId) =>
      _setMissionDecision(missionId, 'cancel');

  /// Décision sur une mission via POST planning.php : { "action": "accept"|"cancel", "mission_id": ... }
  static Future<bool> _setMissionDecision(String missionId, String action) async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return false;
    }

    const url = 'https://appariteur.com/api/users/planning.php';
    try {
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'action': action,
          // Le testeur documente un entier ; on n'envoie la chaine que si
          // l'identifiant n'est pas numerique.
          'mission_id': int.tryParse(missionId) ?? missionId,
        }),
      );

      print('Mission decision ($action) for $missionId -> status ${response.statusCode}, body: ${response.body}');
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          print('Mission $missionId $action : OK');
          return true;
        }
        print('Server responded: ${responseData['message'] ?? 'Unknown error'}');
      } else {
        print('Failed to $action mission. Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error $action mission: $e');
    }
    return false;
  }

  static Future<Map<String, dynamic>?> getCarteData() async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return null;
    }

    const url = 'https://appariteur.com/api/users/carte.php';
    try {
      final response = await ApiHttp.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data;
        } else {
          print('API error getCarteData: ${data}');
        }
      } else {
        print('Failed to get carte data. Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching carte data: $e');
    }
    return null;
  }

  static Future<void> sendFcmToken(String fcmToken, String platform) async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null for sending FCM token');
      return;
    }

    const url = 'https://appariteur.com/api/users/save-fcm-token.php';
    try {
      final response = await ApiHttp.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'token': fcmToken,
          'platform': platform,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('FCM token sent to server: $data');
      } else {
        print('Failed to send FCM token. Status code: ${response.statusCode}, Body: ${response.body}');
      }
    } catch (e) {
      print('Error sending FCM token: $e');
    }
  }

  /// Disponibilites du mois demande (le serveur ne renvoie qu'un mois).
  /// Sans [annee]/[mois], c'est le mois courant cote serveur.
  static Future<List<Disponibilite>?> getDisponibilites(
      {int? annee, int? mois}) async {
    final token = await getToken();
    if (token == null) {
      AppLog.error('DISPO', 'Lecture impossible : aucun jeton en cache.');
      return null;
    }
    final uri = Uri.parse('https://appariteur.com/api/users/disponibilites.php')
        .replace(
      queryParameters: (annee != null && mois != null)
          ? {'annee': annee.toString(), 'mois': mois.toString()}
          : null,
    );
    AppLog.info('DISPO',
        'Lecture des disponibilites ${annee ?? "?"}-${mois?.toString().padLeft(2, '0') ?? "?"}');
    try {
      final response = await ApiHttp.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(utf8.decode(response.bodyBytes));
        if (decoded is Map && decoded['success'] == true) {
          // Une liste vide est une reponse valide (aucune dispo saisie) :
          // renvoyer null ferait croire a une erreur reseau a l'appelant.
          final jours = parseDisponibilites(decoded);
          if (jours.isEmpty) {
            AppLog.warning('DISPO',
                'Le serveur renvoie 0 jour pour ${annee ?? "?"}-${mois ?? "?"} : rien ne sera marque sur le calendrier.');
          } else {
            AppLog.success('DISPO',
                '${jours.length} jour(s) recu(s) : ${jours.map((d) => '${d.date}=${d.hasMatin ? "M" : "-"}${d.hasSoir ? "S" : "-"}').join(", ")}');
          }
          return jours;
        }
        AppLog.error('DISPO',
            'Reponse refusee par le serveur : ${decoded is Map ? (decoded['message'] ?? decoded['error'] ?? decoded) : decoded}');
      } else {
        AppLog.error('DISPO',
            'Echec HTTP ${response.statusCode} a la lecture des disponibilites.');
      }
    } catch (e) {
      AppLog.error('DISPO', 'Erreur reseau a la lecture des disponibilites : $e');
    }

    return null; // Handle errors as you wish
  }

  static Future<bool> deleteUserDocument(String docId) async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return false;
    }

    final response = await ApiHttp.delete(
      Uri.parse('https://appariteur.com/api/users/document.php?doc_id=$docId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      var responseData = jsonDecode(response.body);
      if (responseData['success'] == true) {
        print('Document deleted successfully');
        return true;
      } else {
        print('Server responded with error: ${responseData['message']}');
        return false;
      }
    } else {
      print('HTTP Error while deleting document. Status Code: ${response.statusCode}');
      return false;
    }
  }
  static Future<void> logout() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      prefs.remove('token');
      _loggedUserData = null;
      tokenVar = null;
      prefs.clear();
    } catch (e) {
      print('Erreur lors de la déconnexion : $e');
    }
  }

  static Future<PvResponse?> getPVs() async {
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return null;
      }

      final response = await ApiHttp.get(
        Uri.parse('https://appariteur.com/api/users/getpv.php'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        return PvResponse.fromJson(decodedData);
      } else {
        print('Failed to load PVs. Status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching PVs: $e');
    }
    return null;
  }

  static Future<bool> savePV({
    required int ligneCmdId,
    required String typeExamen,
    required int nbCandidats,
    int? nbPresents,
    int? nbCopiesRemises,
    required String myObs,
    required bool hasSigned,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        print('Error: Token is null');
        return false;
      }

      // Noms de champs attendus par api/users/savepv.php
      // (cf. https://www.appariteur.com/admin/api-tester-users.php)
      final body = jsonEncode({
        'ligne_cmd_id': ligneCmdId,
        'type_examen': typeExamen,
        'nb_candidats': nbCandidats,
        'nb_presents': nbPresents,
        'nb_copies_remises': nbCopiesRemises,
        'observation': myObs,
        'signed': hasSigned,
      });

      final response = await ApiHttp.post(
        Uri.parse('https://appariteur.com/api/users/savepv.php'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: body,
      );

      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        if (decodedData['success'] != true) {
          print('savepv.php a repondu: ${response.body}');
        }
        return decodedData['success'] == true;
      } else {
        print('Failed to save PV. Status code: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error saving PV: $e');
    }
    return false;
  }

  // --------------------------------------------------------------- TCHAT
  // GET  tchat.php[?since_id=N]      -> fil de discussion (et marque comme lu)
  // GET  tchat.php?action=unread_count -> compteur pour le badge
  // POST tchat.php {"message": "..."} -> envoi (cree le fil au premier message)
  // Pas de websocket : le rafraichissement est declenche par l'ecran ou par
  // l'arrivee d'une notification Firebase de type "chat".

  static const String _tchatUrl = 'https://appariteur.com/api/users/tchat.php';

  /// Recupere le fil. [sinceId] permet de ne demander que les nouveaux messages.
  static Future<ChatThread?> getChatMessages({int? sinceId}) async {
    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return null;
    }

    final uri = Uri.parse(_tchatUrl).replace(
      queryParameters:
          sinceId != null ? {'since_id': sinceId.toString()} : null,
    );

    try {
      final response = await ApiHttp.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final thread = ChatThread.fromJson(decoded);
          await _cacheChatPreview(thread);
          return thread;
        }
        print('tchat.php: reponse inattendue ${response.body}');
      } else {
        print('tchat.php GET a echoue (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      print('Erreur lors du chargement du chat: $e');
    }
    return null;
  }

  /// Memorise le dernier message du fil.
  ///
  /// La liste des discussions ne peut pas appeler le GET pour afficher un
  /// apercu : ce GET marque le fil comme lu cote serveur et effacerait la
  /// pastille des non-lus avant meme d'ouvrir la discussion. On garde donc en
  /// local ce que la derniere ouverture a rapporte.
  static Future<void> _cacheChatPreview(ChatThread thread) async {
    if (thread.messages.isEmpty) return;
    final last = thread.messages.last;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chat_last_message', last.message);
    await prefs.setString(
        'chat_last_at', last.sentAt?.toIso8601String() ?? '');
  }

  /// Dernier message connu du fil : (texte, date). Vide si jamais ouvert.
  static Future<({String message, DateTime? sentAt})>
      getCachedChatPreview() async {
    final prefs = await SharedPreferences.getInstance();
    final at = prefs.getString('chat_last_at') ?? '';
    return (
      message: prefs.getString('chat_last_message') ?? '',
      sentAt: at.isEmpty ? null : DateTime.tryParse(at),
    );
  }

  /// Nombre de messages non lus (badge). Renvoie 0 en cas d'echec.
  static Future<int> getChatUnreadCount() async {
    final token = await getToken();
    if (token == null) return 0;

    try {
      final response = await ApiHttp.get(
        Uri.parse('$_tchatUrl?action=unread_count'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['success'] == true) {
          final count = decoded['count'];
          if (count is int) return count;
          return int.tryParse(count.toString()) ?? 0;
        }
      }
    } catch (e) {
      print('Erreur lors du comptage des messages non lus: $e');
    }
    return 0;
  }

  /// Envoie un message. Renvoie true si le serveur confirme.
  static Future<bool> sendChatMessage(String message) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;

    final token = await getToken();
    if (token == null) {
      print('Error: Token is null');
      return false;
    }

    try {
      final response = await ApiHttp.post(
        Uri.parse(_tchatUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'message': trimmed}),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map && decoded['success'] == true) return true;
        print('tchat.php POST: ${response.body}');
      } else {
        print('tchat.php POST a echoue (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      print('Erreur lors de l\'envoi du message: $e');
    }
    return false;
  }

}


