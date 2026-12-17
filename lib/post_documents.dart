import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'attachment_io.dart' if (dart.library.js_interop) 'attachment_web.dart'
    as attachments;
import 'package:pdfrx/pdfrx.dart';

// Save a selected PDF in the app's own folder. SQLite stores the path only.
class PostDocuments {
  static Future<String> savePdf(XFile selected) =>
      attachments.save(selected, 'campusone_pdfs');

  static Future<void> delete(String? path) =>
      attachments.delete(path, 'campusone_pdfs');

  static void openPdf(BuildContext context, String filePath, String name) {
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LocalPdfScreen(path: filePath, title: name),
        ));
  }
}

class PostPdfButton extends StatelessWidget {
  final String path;
  final String name;
  const PostPdfButton({super.key, required this.path, required this.name});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.picture_as_pdf_outlined, color: Colors.red),
        title: Text(name.isEmpty ? 'Attached PDF' : name,
            maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: const Text('Tap to read PDF inside CampusOne'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => PostDocuments.openPdf(context, path, name),
      ),
    );
  }
}

// This viewer uses pdfrx, already used by your original CampusOne app.
// It does not require a separate PDF reader to be installed on the phone.
class LocalPdfScreen extends StatefulWidget {
  final String path;
  final String title;
  const LocalPdfScreen({super.key, required this.path, required this.title});

  @override
  State<LocalPdfScreen> createState() => _LocalPdfScreenState();
}

class _LocalPdfScreenState extends State<LocalPdfScreen> {
  PdfDocument? document;
  String? error;
  int page = 1;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      pdfrxFlutterInitialize();
      final opened = await PdfDocument.openData(
          await attachments.read(widget.path),
          sourceName: widget.title);
      if (!mounted) {
        await opened.dispose();
        return;
      }
      final old = document;
      setState(() {
        document = opened;
        page = 1;
      });
      await old?.dispose();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: load, child: const Text('Retry')),
                  ]),
                ))
              : Column(children: [
                  Expanded(
                      child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: PdfPageView(document: document, pageNumber: page),
                  )),
                  SafeArea(
                      top: false,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed:
                                page <= 1 ? null : () => setState(() => page--),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text('$page/${document!.pages.length}'),
                          IconButton(
                            onPressed: page >= document!.pages.length
                                ? null
                                : () => setState(() => page++),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      )),
                ]),
    );
  }

  @override
  void dispose() {
    document?.dispose();
    super.dispose();
  }
}
