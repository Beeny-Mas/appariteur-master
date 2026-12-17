import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_file_downloader/flutter_file_downloader.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../main.dart';
import '../../data/apihelper.dart';
import '../../models/fichepaie.dart';
import '../../util/app_theme.dart';
import '../../views/widgets/list_card_documents_style.dart';

class FichesPaieChild extends StatefulWidget {
  @override
  _FichesPaieChildState createState() => _FichesPaieChildState();
}

class _FichesPaieChildState extends State<FichesPaieChild> {
  List<FichePaie>? fichesPaie;
  bool _loading = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    initializeNotifications();
    loadFichesPaie();
  }

  Future<void> initializeNotifications() async {
    // Meme icone que le reste de l'app (le drawable "app_icon" n'existe pas).
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_notification');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings();
    const InitializationSettings initializationSettings =
        InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: initializationSettingsIOS);

    // Un echec d'initialisation du plugin ne doit pas empecher l'affichage
    // de la liste des fiches de paie.
    try {
      await flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
      );
    } catch (e) {
      debugPrint('Initialisation des notifications locales impossible: $e');
    }
  }

  void _onDidReceiveNotificationResponse(NotificationResponse response) {
    final String? payload = response.payload;
    print("Notification payload received: $payload");
    if (payload != null) {
      print("Attempting to open file at: $payload");
      final result = OpenFile.open(payload);
      result.then((value) => print("OpenFile result: ${value.message}"));
    }
  }

  Future<void> loadFichesPaie() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final loaded = await AuthApi.getFichesPaie();
      if (!mounted) return;
      setState(() {
        fichesPaie = loaded ?? [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e;
        _loading = false;
      });
    }
  }

  String _fichesCountBadge(int n) {
    if (n <= 0) return 'Aucune fiche';
    if (n == 1) return '1 fiche';
    return '$n fiches';
  }

  void _showFicheInfo(BuildContext context, FichePaie fiche) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Informations'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Période : ${fiche.mois} ${fiche.annee}'),
            const SizedBox(height: 8),
            Text('Généré le : ${fiche.dateCreate}'),
            const SizedBox(height: 8),
            Text('Fichier : ${fiche.fichier}',
                style: Theme.of(ctx).textTheme.bodySmall),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Erreur de chargement des fiches',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: loadFichesPaie,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    final list = fichesPaie ?? [];

    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadFichesPaie,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            DocListSectionHeader(
              title: '',
              countBadgeText: _fichesCountBadge(0),
            ),
            SizedBox(height: MediaQuery.of(context).size.height * 0.12),
            Icon(Icons.receipt_long_outlined,
                size: 64,
                color: DocListTheme.countPillFg.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Aucun bulletin de salaire pour le moment.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadFichesPaie,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.only(left: 20, right: 20, bottom: 32),
        itemCount: list.length + 1,
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) {
            return DocListSectionHeader(
              title: 'Bulletins de salaire',
              countBadgeText: _fichesCountBadge(list.length),
            );
          }
          final fiche = list[index - 1];
          // fiche.fichier est déjà une URL complète retournée par l'API
          final url = fiche.fichier;
          final fileName = url.split('/').last;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DocListCard(
              leading: DocDateBadge(
                monthAbbrev: frenchMonthAbbrev(fiche.mois),
                year: fiche.annee.toString(),
              ),
              title: 'Bulletin de paie — ${fiche.mois} ${fiche.annee}',
              subtitle: 'Généré le ${fiche.dateCreate}',
              onView: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DocumentViewerScreen(url: url),
                ),
              ),
              onDownload: () => FichePayActions.downloadFile(
                url,
                fileName,
                context,
              ),
            ),
          );
        },
      ),
    );
  }
}

class FichePayActions {
  static Future<void> downloadFile(
      String url, String fileName, BuildContext context) async {
    final directory = await getApplicationDocumentsDirectory();
    final savePath = '${directory.path}/$fileName';

    try {
      if (Platform.isAndroid) {
        await FileDownloader.downloadFile(
          url: url,
          name: fileName,
          notificationType: NotificationType.all,
          downloadDestination: DownloadDestinations.publicDownloads,
          onDownloadCompleted: (String path) {
            print("File downloaded to: $path");
          },
        );
      } else if (Platform.isIOS) {
        Dio dio = Dio();

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              content: Row(
                children: [
                  CircularProgressIndicator(
                    color: Colors.blue,
                  ),
                  SizedBox(width: 20),
                  Expanded(child: Text("Téléchargement en cours...")),
                ],
              ),
            );
          },
        );

        await dio.download(url, savePath, onReceiveProgress: (received, total) {
          if (received == total) {
            print("File downloaded to: $savePath");

            Navigator.pop(context);

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                showCloseIcon: true,
                duration: Duration(seconds: 10),
                content: Text('Fichier "$fileName" téléchargé avec succès.'),
                action: SnackBarAction(
                  label: 'Ouvrir',
                  onPressed: () {
                    print("Attempting to open file at: $savePath");
                    OpenFile.open(savePath).then(
                        (value) => print("OpenFile result: ${value.message}"));
                  },
                ),
              ),
            );
          }
        });
      }
    } catch (e) {
      if (Platform.isIOS) {
        Navigator.pop(context);
      }

      print("Error during file download: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du téléchargement: $e'),
        ),
      );
    }
  }
}

class DocumentViewerScreen extends StatelessWidget {
  final String url;

  const DocumentViewerScreen({Key? key, required this.url}) : super(key: key);

  bool get _isImage {
    final lower = url.toLowerCase();
    return lower.endsWith('.png') || lower.endsWith('.jpg') || lower.endsWith('.jpeg');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiche de Paie'),
      ),
      body: _isImage
          ? InteractiveViewer(
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) =>
                      const Center(child: Text('Impossible de charger l\'image.')),
                ),
              ),
            )
          : SfPdfViewer.network(url),
    );
  }
}
