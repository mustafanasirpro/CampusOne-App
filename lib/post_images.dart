import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'attachment_io.dart' if (dart.library.js_interop) 'attachment_web.dart'
    as attachments;

// Photos live in the app's own folder. SQLite only remembers their paths.
class PostImages {
  static Future<String> save(XFile picked) =>
      attachments.save(picked, 'campusone_photos');

  static Future<void> delete(String? path) =>
      attachments.delete(path, 'campusone_photos');
}

// Same simple image display reused on a post and its details page.
class PostPhoto extends StatelessWidget {
  final String? path;
  final XFile? picked;
  final double height;
  final BoxFit fit;

  const PostPhoto(
      {super.key,
      this.path,
      this.picked,
      this.height = 190,
      this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FutureBuilder(
        future: picked?.readAsBytes() ?? attachments.read(path!),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          Widget unavailable() =>
              const Center(child: Text('Image unavailable'));
          if (!snapshot.hasData) return unavailable();
          return Image.memory(snapshot.data!,
              width: double.infinity,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => unavailable());
        },
      ),
    );
  }
}
