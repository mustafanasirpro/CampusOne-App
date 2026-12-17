import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<Directory> _folder(String name) async {
  final documents = await getApplicationDocumentsDirectory();
  return Directory(path.join(documents.path, name));
}

Future<String> save(XFile picked, String folderName) async {
  final folder = await _folder(folderName);
  await folder.create(recursive: true);
  final name = picked.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final filename = '${DateTime.now().microsecondsSinceEpoch}_$name';
  final file = File(path.join(folder.path, filename));
  await file.writeAsBytes(await picked.readAsBytes(), flush: true);
  return file.path;
}

Future<Uint8List> read(String reference) => File(reference).readAsBytes();

Future<void> delete(String? reference, String folderName) async {
  if (reference == null || reference.isEmpty) return;
  final folder = await _folder(folderName);
  if (!path.isWithin(folder.path, reference)) return;
  final file = File(reference);
  if (await file.exists()) await file.delete();
}
