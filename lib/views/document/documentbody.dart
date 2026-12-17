import 'dart:io';

import 'package:appariteur/views/document/adddDocument.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_downloader/flutter_file_downloader.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../data/apihelper.dart';
import '../../models/userdoc.dart';
import '../../util/app_theme.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';
import '../widgets/list_card_documents_style.dart';

class DocumentShild extends StatefulWidget {
  const DocumentShild({Key? key}) : super(key: key);

  @override
  State<DocumentShild> createState() => _DocumentShildState();
}

class _DocumentShildState extends State<DocumentShild> {
  DocumentResponse? documentResponse;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    ShowUserDoc();
  }

  Future<void> ShowUserDoc() async {
    setState(() => isLoading = true);
    final response = await AuthApi.getUserDocuments();
    if (mounted) {
      setState(() {
        documentResponse = response;
        isLoading = false;
      });
    }
  }

  Future<void> confirmAndDeleteDocument(int? docFourniId) async {
    if (docFourniId == null) return;
    final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Supprimer le document'),
              content: const Text(
                  'Êtes-vous sûr de vouloir supprimer ce document? Cette action est irréversible.'),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Annuler'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Supprimer'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (shouldDelete) {
      final success = await AuthApi.deleteUserDocument(docFourniId.toString());
      if (success) {
        await ShowUserDoc();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Document supprimé avec succès.')));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Erreur lors de la suppression du document.')));
        }
      }
    }
  }

  Future<void> downloadFile(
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
                children: const [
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
                duration: const Duration(seconds: 10),
                content: Text('Fichier "$fileName" téléchargé avec succès.'),
                action: SnackBarAction(
                  label: 'Ouvrir',
                  onPressed: () {
                    OpenFile.open(savePath);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'documents'),
      appBar: TopBarS(
        showBackButton: true,
        onNotificationPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => NotifScreen()),
          );
        },
        PageName: "Mes documents",
      ),
      backgroundColor: DocListTheme.pageBackground,
      body: RefreshIndicator(
        onRefresh: ShowUserDoc,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : (documentResponse == null
                ? const Center(child: Text('Erreur de chargement.'))
                : _buildContent(context)),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final progression = documentResponse!.progression;
    final documents = documentResponse!.data;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Progress Bar Header
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: const Color(0xFF1E234B),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Dossier complété à ${progression.pct} %',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${progression.fournis}/${progression.total}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${progression.fournis} document${progression.fournis > 1 ? 's' : ''} fourni${progression.fournis > 1 ? 's' : ''} sur ${progression.total}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progression.total > 0
                        ? progression.fournis / progression.total
                        : 0,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2CB674)),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Info Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF5FE),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD6E4F8)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Color(0xFF3260A6), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(color: Color(0xFF3260A6), fontSize: 13),
                      children: [
                        TextSpan(
                            text: 'Formats acceptés : PDF, JPG, PNG — taille maximale : 3 Mo. ',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        TextSpan(
                            text: 'Si votre fichier est trop lourd, compressez-le gratuitement.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Document Grid
          ...documents.map((doc) => _buildDocumentCard(doc, context)).toList(),
          const SizedBox(height: 80), // Padding for scrolling
        ],
      ),
    );
  }

  Widget _buildDocumentCard(UserDoc doc, BuildContext context) {
    bool isFourni = doc.fourni;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFourni ? const Color(0xFFD3F2E3) : const Color(0xFFF2D3D3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isFourni ? const Color(0xFFE8F8F0) : const Color(0xFFFBE8E8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.insert_drive_file_outlined,
                  color: isFourni ? const Color(0xFF2CB674) : const Color(0xFFD34545),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isFourni ? const Color(0xFFD3F2E3) : const Color(0xFFFBE8E8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  doc.statutLabel.toUpperCase(),
                  style: TextStyle(
                    color: isFourni ? const Color(0xFF2CB674) : const Color(0xFFD34545),
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            doc.libelle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            isFourni
                ? 'Fourni le ${doc.dateFourni != null ? doc.dateFourni!.split(' ')[0] : ''}'
                : 'Document manquant',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 16),
          if (isFourni)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildActionButton('Voir', Icons.visibility_outlined, () {
                  if (doc.url != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DocumentViewerScreen(url: doc.url!),
                      ),
                    );
                  }
                }),
                _buildActionButton('Télécharger', Icons.file_download_outlined, () {
                  if (doc.url != null) {
                    final fileName = doc.url!.split('/').last;
                    downloadFile(doc.url!, fileName, context);
                  }
                }),
                _buildActionButton('Remplacer', Icons.upload_file_outlined, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => DocumentUploadPage(docId: doc.docId)),
                  ).then((_) => ShowUserDoc());
                }),
                _buildActionButton('Supprimer', Icons.delete_outline, () {
                  confirmAndDeleteDocument(doc.docFourniId);
                }, isDanger: true),
              ],
            )
          else
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DocumentUploadPage(docId: doc.docId)),
                ).then((_) => ShowUserDoc());
              },
              icon: const Icon(Icons.upload, size: 18),
              label: const Text('Uploader'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD34545),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, IconData icon, VoidCallback onPressed, {bool isDanger = false}) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: isDanger ? const Color(0xFFD34545) : Colors.black87),
      label: Text(
        label,
        style: TextStyle(
          color: isDanger ? const Color(0xFFD34545) : Colors.black87,
          fontSize: 12,
        ),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        side: BorderSide(color: isDanger ? const Color(0xFFF2D3D3) : Colors.grey.shade300),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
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
        title: const Text('Document'),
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
