import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

final localFactory = databaseFactory;

Future<String> databasePath(String name) async =>
    path.join(await localFactory.getDatabasesPath(), name);
