import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:sqflite/sqflite.dart';

import 'database_platform_web.dart';

Future<Database> _open() => localFactory.openDatabase(
      'campusone_attachments.db',
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE attachments (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'folder TEXT NOT NULL, content BLOB NOT NULL)',
        ),
      ),
    );

Future<String> save(XFile picked, String folder) async {
  final db = await _open();
  final id = await db.insert('attachments', {
    'folder': folder,
    'content': await picked.readAsBytes(),
  });
  return '$id';
}

Future<Uint8List> read(String reference) async {
  final db = await _open();
  final rows = await db.query('attachments',
      columns: ['content'], where: 'id = ?', whereArgs: [int.parse(reference)]);
  if (rows.isEmpty) throw StateError('Attachment unavailable.');
  return rows.single['content'] as Uint8List;
}

Future<void> delete(String? reference, String folder) async {
  final id = int.tryParse(reference ?? '');
  if (id == null) return;
  final db = await _open();
  await db.delete('attachments',
      where: 'id = ? AND folder = ?', whereArgs: [id, folder]);
}
