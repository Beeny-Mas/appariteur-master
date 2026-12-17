import 'package:flutter/foundation.dart';

/// Niveau d'une ligne de journal.
enum AppLogLevel { info, success, warning, error }

/// Journalisation de l'application.
///
/// Chaque evenement est ecrit dans la console (`debugPrint`, donc visible avec
/// `flutter run` ou dans les journaux du telephone en debug) avec une heure, un
/// niveau et un tag : `API`, `DISPO`, `MISSIONS`, `AUTH`, `INSCRIPTION`, `APP`.
///
/// Les jetons et mots de passe sont **caviardes** avant ecriture : une sortie
/// de journal peut etre copiee et transmise sans exposer de secret.
///
/// En production (`kDebugMode` faux), seuls les avertissements et les erreurs
/// sont ecrits, pour ne pas noyer les journaux du telephone.
class AppLog {
  AppLog._();

  static void info(String tag, String message) =>
      _write(AppLogLevel.info, tag, message);

  static void success(String tag, String message) =>
      _write(AppLogLevel.success, tag, message);

  static void warning(String tag, String message) =>
      _write(AppLogLevel.warning, tag, message);

  static void error(String tag, String message) =>
      _write(AppLogLevel.error, tag, message);

  static void _write(AppLogLevel level, String tag, String message) {
    final audible = kDebugMode ||
        level == AppLogLevel.warning ||
        level == AppLogLevel.error;
    if (!audible) return;
    debugPrint('${_time()} ${_label(level)} [$tag] ${redact(message)}');
  }

  static String _time() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
  }

  static String _label(AppLogLevel level) {
    switch (level) {
      case AppLogLevel.success:
        return 'OK ';
      case AppLogLevel.warning:
        return '!! ';
      case AppLogLevel.error:
        return 'ERR';
      case AppLogLevel.info:
        return '·  ';
    }
  }

  /// Retire jetons et mots de passe d'un texte avant de l'ecrire.
  static String redact(String input) {
    var out = input;
    // "token": "eyJ...", "passwordUser": "...", "authorization": "..."
    out = out.replaceAllMapped(
      RegExp(
        r'("(?:token|access_token|refresh_token|api_key|authorization|'
        r'password[A-Za-z_]*|passwordUser|password)"\s*:\s*")[^"]*(")',
        caseSensitive: false,
      ),
      (m) => '${m[1]}<masque>${m[2]}',
    );
    // Authorization: Bearer xxxxx
    out = out.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9._\-]+', caseSensitive: false),
      'Bearer <masque>',
    );
    // Forme non quote (Map.toString()) : {password: secret, token: abc}
    out = out.replaceAllMapped(
      RegExp(
        r'\b(password[A-Za-z_]*|token)\s*[:=]\s*[^,\s}]+',
        caseSensitive: false,
      ),
      (m) => '${m[1]}: <masque>',
    );
    // Jeton JWT nu (commence par eyJ...).
    out = out.replaceAll(
      RegExp(r'eyJ[A-Za-z0-9._\-]{10,}'),
      '<jeton masque>',
    );
    return out;
  }
}
