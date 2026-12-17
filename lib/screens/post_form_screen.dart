import 'package:flutter/foundation.dart';

import 'package:file_selector/file_selector.dart' show openFile, XTypeGroup;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../categories.dart';
import '../database_helper.dart';
import '../post_documents.dart';
import '../post_images.dart';

// The same simple form handles all six post categories.
class PostFormScreen extends StatefulWidget {
  final String category;
  final int userId;
  final Map<String, Object?>? post;

  const PostFormScreen(
      {super.key, required this.category, required this.userId, this.post});

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  final formKey = GlobalKey<FormState>();
  final picker = ImagePicker();
  late final TextEditingController title;
  late final TextEditingController details;
  late final TextEditingController extra;

  XFile? newPhoto;
  String? savedPhoto;
  XFile? newPdf;
  String? savedPdfPath;
  String? savedPdfName;
  bool saving = false;

  bool get isNotes => widget.category == 'notes';

  @override
  void initState() {
    super.initState();
    title = TextEditingController(text: widget.post?['title'] as String? ?? '');
    details =
        TextEditingController(text: widget.post?['details'] as String? ?? '');
    extra = TextEditingController(text: widget.post?['extra'] as String? ?? '');
    savedPhoto = widget.post?['image_path'] as String?;
    savedPdfPath = widget.post?['pdf_path'] as String?;
    savedPdfName = widget.post?['pdf_name'] as String?;
    if (!kIsWeb) recoverInterruptedPick();
  }

  Future<void> recoverInterruptedPick() async {
    try {
      final lost = await picker.retrieveLostData();
      if (!lost.isEmpty &&
          lost.files != null &&
          lost.files!.isNotEmpty &&
          mounted) {
        setState(() => newPhoto = lost.files!.first);
      }
    } catch (_) {
      // Ignore if Android has no interrupted picker action.
    }
  }

  @override
  void dispose() {
    title.dispose();
    details.dispose();
    extra.dispose();
    super.dispose();
  }

  void showError(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> pickPhoto(ImageSource source) async {
    try {
      final photo = await picker.pickImage(
          source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
      if (photo != null && mounted) setState(() => newPhoto = photo);
    } catch (error) {
      showError('Could not select image: $error');
    }
  }

  Future<void> pickPdf() async {
    try {
      // Same file_selector package as the original working CampusOne.
      final selected = await openFile(acceptedTypeGroups: const [
        XTypeGroup(
            label: 'PDF',
            extensions: ['pdf'],
            mimeTypes: ['application/pdf'],
            uniformTypeIdentifiers: ['com.adobe.pdf']),
      ]);
      if (selected == null) return;
      if (!selected.name.toLowerCase().endsWith('.pdf')) {
        showError('Please select a PDF file.');
        return;
      }
      if (await selected.length() > 20 * 1024 * 1024) {
        showError('Please select a PDF smaller than 20 MB.');
        return;
      }
      if (mounted) setState(() => newPdf = selected);
    } catch (error) {
      showError('Could not choose PDF: $error');
    }
  }

  void removePhoto() => setState(() {
        newPhoto = null;
        savedPhoto = null;
      });
  void removePdf() => setState(() {
        newPdf = null;
        savedPdfPath = null;
        savedPdfName = null;
      });

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    String? copiedPhoto;
    String? copiedPdf;
    try {
      if (newPhoto != null) copiedPhoto = await PostImages.save(newPhoto!);
      if (newPdf != null) {
        copiedPdf = await PostDocuments.savePdf(newPdf!);
      }
      final finalPhoto = copiedPhoto ?? savedPhoto;
      final finalPdf = copiedPdf ?? savedPdfPath;
      final finalPdfName = copiedPdf == null ? savedPdfName : newPdf?.name;

      if (widget.post == null) {
        await DatabaseHelper.instance.addPost(widget.userId, widget.category,
            title.text, details.text, extra.text,
            imagePath: finalPhoto, pdfPath: finalPdf, pdfName: finalPdfName);
      } else {
        await DatabaseHelper.instance.updatePost(widget.post!['id'] as int,
            widget.userId, title.text, details.text, extra.text,
            imagePath: finalPhoto, pdfPath: finalPdf, pdfName: finalPdfName);
        final oldPhoto = widget.post!['image_path'] as String?;
        final oldPdf = widget.post!['pdf_path'] as String?;
        if (oldPhoto != finalPhoto) {
          try {
            await PostImages.delete(oldPhoto);
          } catch (_) {/* cleanup */}
        }
        if (oldPdf != finalPdf) {
          try {
            await PostDocuments.delete(oldPdf);
          } catch (_) {/* cleanup */}
        }
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (copiedPhoto != null) {
        try {
          await PostImages.delete(copiedPhoto);
        } catch (_) {/* cleanup */}
      }
      if (copiedPdf != null) {
        try {
          await PostDocuments.delete(copiedPdf);
        } catch (_) {/* cleanup */}
      }
      showError('Could not save post: $error');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = getCategory(widget.category);
    final previewPhoto = newPhoto?.path ?? savedPhoto;
    final previewPdf = newPdf != null || savedPdfPath != null;
    final previewPdfName = newPdf?.name ?? savedPdfName;
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.post == null
              ? 'Add ${info.title}'
              : 'Edit ${info.title}')),
      body: Center(
          child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: title,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter a title'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: details,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    helperText: 'Add text or attach a photo / PDF',
                  ),
                  validator: (v) {
                    final hasImage = newPhoto != null || savedPhoto != null;
                    final hasPdf = newPdf != null || savedPdfPath != null;
                    if ((v == null || v.trim().isEmpty) &&
                        !hasImage &&
                        !hasPdf) {
                      return 'Enter a description or attach a file';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: extra,
                  decoration: InputDecoration(labelText: info.extraLabel),
                ),
                const SizedBox(height: 24),
                const Text('Post image (optional)',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                const Text(
                    'Add a photo or a screenshot. Available in every section.'),
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 8, children: [
                  OutlinedButton.icon(
                    onPressed:
                        saving ? null : () => pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'),
                  ),
                  if (!kIsWeb)
                    OutlinedButton.icon(
                      onPressed:
                          saving ? null : () => pickPhoto(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Camera'),
                    ),
                ]),
                if (previewPhoto != null && previewPhoto.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  PostPhoto(
                      path: savedPhoto,
                      picked: newPhoto,
                      height: 200,
                      fit: BoxFit.contain),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: saving ? null : removePhoto,
                      icon: const Icon(Icons.close),
                      label: const Text('Remove image'),
                    ),
                  ),
                ],
                if (isNotes) ...[
                  const SizedBox(height: 20),
                  const Text('Study notes PDF (optional)',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  const Text('Choose a PDF (maximum 20 MB).'),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: saving ? null : pickPdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Choose PDF'),
                    ),
                  ),
                  if (previewPdf) ...[
                    const SizedBox(height: 8),
                    Card(
                        child: ListTile(
                      leading:
                          const Icon(Icons.picture_as_pdf, color: Colors.red),
                      title: Text(previewPdfName ?? 'Selected PDF',
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                          onPressed: saving ? null : removePdf,
                          tooltip: 'Remove PDF',
                          icon: const Icon(Icons.close)),
                    )),
                  ],
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: saving ? null : save,
                  icon: const Icon(Icons.send),
                  label: Text(saving ? 'Saving...' : 'Publish post'),
                ),
              ],
            ),
          ),
        ),
      )),
    );
  }
}
