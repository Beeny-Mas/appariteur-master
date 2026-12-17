import 'dart:convert';

import 'package:http/http.dart' as http;

import '../util/app_log.dart';

/// Enveloppe des appels HTTP de l'application.
///
/// Chaque requete et chaque reponse est ecrite dans le journal ([AppLog]) avec
/// le tag `API` : methode, chemin, duree, code HTTP et debut du corps. Les
/// signatures sont identiques a celles de `package:http`, il suffit donc de
/// remplacer `http.` par `ApiHttp.` sur un appel pour le rendre visible.
///
/// Le corps est tronque ([\_maxBody]) et les secrets sont masques par
/// [AppLog.redact].
class ApiHttp {
  ApiHttp._();

  static const int _maxBody = 1500;

  static Future<http.Response> get(
    Uri url, {
    Map<String, String>? headers,
  }) =>
      _run('GET', url, headers, () => http.get(url, headers: headers));

  static Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) =>
      _run(
        'POST',
        url,
        headers,
        () => http.post(url, headers: headers, body: body, encoding: encoding),
        body: body,
      );

  static Future<http.Response> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) =>
      _run(
        'PUT',
        url,
        headers,
        () => http.put(url, headers: headers, body: body, encoding: encoding),
        body: body,
      );

  static Future<http.Response> delete(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) =>
      _run(
        'DELETE',
        url,
        headers,
        () => http.delete(url, headers: headers, body: body, encoding: encoding),
        body: body,
      );

  /// Envoi d'une requete deja construite (upload multipart).
  ///
  /// Le corps n'est pas lu — le flux doit rester disponible pour l'appelant —
  /// on journalise donc l'envoi et le code de reponse.
  static Future<http.StreamedResponse> sendStreamed(
      http.BaseRequest request) async {
    final watch = Stopwatch()..start();
    AppLog.info('API', '${request.method} ${_short(request.url)} (envoi fichier)');
    try {
      final response = await request.send();
      watch.stop();
      final line = '${request.method} ${_short(request.url)} -> '
          '${response.statusCode} (${watch.elapsedMilliseconds} ms)';
      if (response.statusCode >= 200 && response.statusCode < 300) {
        AppLog.success('API', line);
      } else {
        AppLog.error('API', line);
      }
      return response;
    } catch (e) {
      watch.stop();
      AppLog.error('API',
          '${request.method} ${_short(request.url)} a echoue apres ${watch.elapsedMilliseconds} ms: $e');
      rethrow;
    }
  }

  static Future<http.Response> _run(
    String method,
    Uri url,
    Map<String, String>? headers,
    Future<http.Response> Function() send, {
    Object? body,
  }) async {
    final watch = Stopwatch()..start();
    final cible = '$method ${_short(url)}';
    if (body != null) {
      AppLog.info('API', '$cible\n  envoye : ${_preview(body)}');
    } else {
      AppLog.info('API', cible);
    }

    try {
      final response = await send();
      watch.stop();
      final line = '$cible -> ${response.statusCode} '
          '(${watch.elapsedMilliseconds} ms, ${response.bodyBytes.length} o)';
      final detail = _preview(response.body);
      final complet = detail.isEmpty ? line : '$line\n  recu : $detail';

      if (response.statusCode >= 200 && response.statusCode < 300) {
        AppLog.success('API', complet);
      } else {
        AppLog.error('API', complet);
      }
      return response;
    } catch (e) {
      watch.stop();
      AppLog.error('API',
          '$cible a echoue apres ${watch.elapsedMilliseconds} ms : $e');
      rethrow;
    }
  }

  static String _preview(Object? body) {
    if (body == null) return '';
    String text;
    if (body is String) {
      text = body;
    } else if (body is List<int>) {
      text = utf8.decode(body, allowMalformed: true);
    } else {
      text = body.toString();
    }
    text = text.trim();
    if (text.isEmpty) return '(corps vide)';
    if (text.length > _maxBody) {
      return '${text.substring(0, _maxBody)}… (${text.length} caracteres)';
    }
    return text;
  }

  static String _short(Uri url) {
    final path = url.path.isEmpty ? '/' : url.path;
    final query = url.query.isEmpty ? '' : '?${url.query}';
    final host = url.host.contains('appariteur.com') ? '' : '${url.host}';
    return '$host$path$query';
  }
}
