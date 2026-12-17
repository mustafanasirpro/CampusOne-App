import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import 'database_platform.dart'
    if (dart.library.js_interop) 'database_platform_web.dart'
    as platform;
import 'firebase_backend.dart';
import 'post_images.dart';
import 'post_documents.dart';

// SQLite stores device posts and supports the standalone demo.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  Future<Database>? _database;

  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async {
    try {
      return await platform.localFactory.openDatabase(
        await platform.databasePath(
          FirebaseBackend.enabled
              ? 'campusone_firebase_${FirebaseBackend.projectId}.db'
              : 'campusone_simple.db',
        ),
        options: OpenDatabaseOptions(
          version: 4,
          onUpgrade: (db, oldVersion, newVersion) async {
            // Version 2 adds real problem-solving workflows to older installations.
            if (oldVersion < 2) {
              await db.execute(
                "ALTER TABLE posts ADD COLUMN status TEXT NOT NULL DEFAULT 'open'",
              );
              await db.execute('''
            CREATE TABLE post_actions (
              post_id INTEGER NOT NULL,
              user_id INTEGER NOT NULL,
              action TEXT NOT NULL,
              PRIMARY KEY(post_id, user_id, action),
              FOREIGN KEY(post_id) REFERENCES posts(id) ON DELETE CASCADE,
              FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
            )
          ''');
            }
            // V3: optional image for all categories. Existing posts keep null.
            if (oldVersion < 3) {
              await db.execute('ALTER TABLE posts ADD COLUMN image_path TEXT');
            }
            // V4: PDF notes and images in discussion replies. Preserve old data.
            if (oldVersion < 4) {
              await db.execute('ALTER TABLE posts ADD COLUMN pdf_path TEXT');
              await db.execute('ALTER TABLE posts ADD COLUMN pdf_name TEXT');
              await db.execute(
                'ALTER TABLE replies ADD COLUMN image_path TEXT',
              );
            }
          },
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: (db, version) async {
            await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            salt TEXT NOT NULL,
            password_hash TEXT NOT NULL
          )
        ''');
            await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            user_id INTEGER
          )
        ''');
            await db.insert('session', {'id': 1, 'user_id': null});
            await db.execute('''
          CREATE TABLE posts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            category TEXT NOT NULL,
            title TEXT NOT NULL,
            details TEXT NOT NULL,
            extra TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'open',
            image_path TEXT,
            pdf_path TEXT,
            pdf_name TEXT,
            created_at TEXT NOT NULL,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
            await db.execute('''
          CREATE TABLE replies (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            post_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            message TEXT NOT NULL,
            image_path TEXT,
            created_at TEXT NOT NULL,
            FOREIGN KEY(post_id) REFERENCES posts(id) ON DELETE CASCADE,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
            await db.execute('''
          CREATE TABLE post_actions (
            post_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            action TEXT NOT NULL,
            PRIMARY KEY(post_id, user_id, action),
            FOREIGN KEY(post_id) REFERENCES posts(id) ON DELETE CASCADE,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
            await db.execute('''
          CREATE TABLE timetable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            subject TEXT NOT NULL,
            day TEXT NOT NULL,
            time TEXT NOT NULL,
            room TEXT NOT NULL,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
          },
        ),
      );
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  // For a teaching demo only. Real authentication needs a secure server
  // and a specialized password hash such as Argon2 or bcrypt.
  String _makeSalt() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  Future<Map<String, Object?>?> _firebaseAccount() async {
    final user = FirebaseBackend.auth.currentUser;
    if (user == null) return null;
    final db = await database;
    // Keep the local integer foreign keys stable across Firebase sign-ins.
    final key = 'firebase:${user.uid}';
    final name = user.displayName ?? user.email ?? 'CampusOne student';
    final id = await db.transaction((transaction) async {
      await transaction.insert('users', {
        'name': name,
        'email': key,
        'salt': '',
        'password_hash': '',
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await transaction.update(
        'users',
        {'name': name},
        where: 'email = ?',
        whereArgs: [key],
      );
      final rows = await transaction.query(
        'users',
        columns: ['id'],
        where: 'email = ?',
        whereArgs: [key],
      );
      return rows.single['id'];
    });
    return {'id': id, 'name': name, 'email': user.email};
  }

  Future<Map<String, Object?>?> authenticate(
    String email,
    String password, {
    String? name,
  }) async {
    if (FirebaseBackend.enabled) {
      final auth = FirebaseBackend.auth;
      if (name == null) {
        await auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } else {
        final credential = await auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        await credential.user!.updateDisplayName(name.trim());
      }
      return _firebaseAccount();
    }
    if (name != null) {
      final id = await register(name, email, password);
      await seedWelcomeData(id);
    }
    return signIn(email, password);
  }

  Future<int> register(String name, String email, String password) async {
    final db = await database;
    final salt = _makeSalt();
    return db.insert('users', {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'salt': salt,
      'password_hash': _hash(password, salt),
    });
  }

  Future<Map<String, Object?>?> signIn(String email, String password) async {
    final db = await database;
    final matches = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (matches.isEmpty) return null;
    final user = matches.first;
    if (_hash(password, user['salt'] as String) != user['password_hash']) {
      return null;
    }
    await db.update('session', {'user_id': user['id']}, where: 'id = 1');
    return {'id': user['id'], 'name': user['name'], 'email': user['email']};
  }

  Future<Map<String, Object?>?> currentUser() async {
    if (FirebaseBackend.enabled) return _firebaseAccount();
    final db = await database;
    final result = await db.rawQuery('''
      SELECT users.id, users.name, users.email
      FROM session JOIN users ON session.user_id = users.id
      WHERE session.id = 1
    ''');
    return result.isEmpty ? null : result.first;
  }

  Future<void> signOut() async {
    if (FirebaseBackend.enabled) return FirebaseBackend.auth.signOut();
    final db = await database;
    await db.update('session', {'user_id': null}, where: 'id = 1');
  }

  // INSERT, SELECT, UPDATE and DELETE for the six campus categories.
  Future<List<Map<String, Object?>>> getPosts(
    String? category, {
    String search = '',
  }) async {
    final db = await database;
    return db.rawQuery(
      '''
      SELECT posts.*, users.name AS author
      FROM posts JOIN users ON users.id = posts.user_id
      WHERE (? IS NULL OR category = ?)
        AND (title LIKE ? OR details LIKE ? OR extra LIKE ?)
      ORDER BY posts.id DESC
    ''',
      [category, category, '%$search%', '%$search%', '%$search%'],
    );
  }

  Future<int> addPost(
    int userId,
    String category,
    String title,
    String details,
    String extra, {
    String? imagePath,
    String? pdfPath,
    String? pdfName,
  }) async {
    final db = await database;
    return db.insert('posts', {
      'user_id': userId,
      'category': category,
      'title': title.trim(),
      'details': details.trim(),
      'extra': extra.trim(),
      'image_path': imagePath,
      'pdf_path': pdfPath,
      'pdf_name': pdfName,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updatePost(
    int id,
    int userId,
    String title,
    String details,
    String extra, {
    String? imagePath,
    String? pdfPath,
    String? pdfName,
  }) async {
    final db = await database;
    await db.update(
      'posts',
      {
        'title': title.trim(),
        'details': details.trim(),
        'extra': extra.trim(),
        'image_path': imagePath,
        'pdf_path': pdfPath,
        'pdf_name': pdfName,
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<void> deletePost(int id, int userId) async {
    final db = await database;
    // Only the author can delete a post and its attached photo.
    final rows = await db.query(
      'posts',
      columns: ['image_path', 'pdf_path'],
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final images = await db.query(
      'replies',
      columns: ['image_path'],
      where: 'post_id = ?',
      whereArgs: [id],
    );
    await db.delete(
      'posts',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    // Removing an obsolete photo keeps the phone's storage tidy.
    try {
      await PostImages.delete(rows.first['image_path'] as String?);
      await PostDocuments.delete(rows.first['pdf_path'] as String?);
      for (final row in images) {
        await PostImages.delete(row['image_path'] as String?);
      }
    } catch (_) {
      // Database deletion still succeeds if file cleanup fails.
    }
  }

  Future<List<Map<String, Object?>>> getReplies(int postId) async {
    final db = await database;
    return db.rawQuery(
      '''
      SELECT replies.*, users.name AS author
      FROM replies JOIN users ON users.id = replies.user_id
      WHERE post_id = ? ORDER BY replies.id ASC
    ''',
      [postId],
    );
  }

  Future<void> addReply(
    int postId,
    int userId,
    String message, {
    String? imagePath,
  }) async {
    final db = await database;
    await db.insert('replies', {
      'post_id': postId,
      'user_id': userId,
      'message': message.trim(),
      'image_path': imagePath,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getClasses(int userId) async {
    if (FirebaseBackend.enabled) return FirebaseBackend.getClasses();
    final db = await database;
    return db.query(
      'timetable',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );
  }

  Future<void> addClass(
    int userId,
    String subject,
    String day,
    String time,
    String room,
  ) async {
    if (FirebaseBackend.enabled) {
      return FirebaseBackend.addClass(
        subject.trim(),
        day,
        time.trim(),
        room.trim(),
      );
    }
    final db = await database;
    // Prevent two classes from being entered in exactly the same slot.
    final existing = await db.query(
      'timetable',
      where: 'user_id = ? AND day = ? AND time = ?',
      whereArgs: [userId, day, time.trim()],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw Exception('You already have a class at this day and time.');
    }
    await db.insert('timetable', {
      'user_id': userId,
      'subject': subject.trim(),
      'day': day,
      'time': time.trim(),
      'room': room.trim(),
    });
  }

  Future<void> deleteClass(Object id, int userId) async {
    if (FirebaseBackend.enabled) {
      return FirebaseBackend.deleteClass(id as String);
    }
    final db = await database;
    await db.delete(
      'timetable',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<int> countMyPosts(int userId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM posts WHERE user_id = ?',
      [userId],
    );
    return (result.first['total'] as int?) ?? 0;
  }

  // A few clearly labeled sample records make the first login useful.
  // They belong to the newly created local account and can be edited/deleted.
  Future<void> seedWelcomeData(int userId) async {
    await addPost(
      userId,
      'notes',
      'Data Structures - Linked List',
      'A linked list stores data in nodes. Each node points to the next node.',
      'CS-201 • Sample',
    );
    await addPost(
      userId,
      'questions',
      'What is the difference between stack and queue?',
      'Please explain LIFO and FIFO with a simple example.',
      'Data Structures • Sample',
    );
    await addPost(
      userId,
      'marketplace',
      'Used programming book',
      'Second-hand programming textbook in good condition.',
      'Rs. 750 • Sample',
    );
    await addPost(
      userId,
      'lost_found',
      'Lost student card',
      'A student card was lost near the library.',
      'Library • Sample',
    );
    await addPost(
      userId,
      'events',
      'Campus cultural day',
      'Music, art, food stalls and student activities on campus.',
      'Friday • Main Ground • Sample',
    );
    await addPost(
      userId,
      'internships',
      'Flutter intern',
      'Practice opportunity for students learning Flutter and Dart.',
      'Demo Company • Sample',
    );
    await addClass(
      userId,
      'Data Structures',
      'Monday',
      '09:00 - 10:30',
      'CS-201',
    );
    await addClass(
      userId,
      'Web Technologies',
      'Tuesday',
      '11:00 - 12:30',
      'Lab-2',
    );
  }

  // Real workflow: owner closes or reopens an issue; everyone sees its status.
  Future<void> updateStatus(int postId, int userId, String status) async {
    final db = await database;
    await db.update(
      'posts',
      {'status': status},
      where: 'id = ? AND user_id = ?',
      whereArgs: [postId, userId],
    );
  }

  // A saved note, event RSVP or marketplace interest is stored in SQLite.
  Future<bool> hasAction(int postId, int userId, String action) async {
    final db = await database;
    final rows = await db.query(
      'post_actions',
      where: 'post_id = ? AND user_id = ? AND action = ?',
      whereArgs: [postId, userId, action],
    );
    return rows.isNotEmpty;
  }

  Future<bool> toggleAction(int postId, int userId, String action) async {
    final db = await database;
    final existing = await hasAction(postId, userId, action);
    if (existing) {
      await db.delete(
        'post_actions',
        where: 'post_id = ? AND user_id = ? AND action = ?',
        whereArgs: [postId, userId, action],
      );
    } else {
      await db.insert('post_actions', {
        'post_id': postId,
        'user_id': userId,
        'action': action,
      });
    }
    return !existing;
  }

  Future<int> countActions(int postId, String action) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM post_actions WHERE post_id = ? AND action = ?',
      [postId, action],
    );
    return (rows.first['total'] as int?) ?? 0;
  }

  Future<Map<String, int>> dashboardStats() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT category, COUNT(*) AS total FROM posts GROUP BY category
    ''');
    return {
      for (final row in rows) row['category'] as String: row['total'] as int,
    };
  }

  Future<List<Map<String, Object?>>> mySavedPosts(int userId) async {
    final db = await database;
    return db.rawQuery(
      '''
      SELECT posts.*, users.name AS author, post_actions.action
      FROM post_actions
      JOIN posts ON posts.id = post_actions.post_id
      JOIN users ON users.id = posts.user_id
      WHERE post_actions.user_id = ?
      ORDER BY posts.id DESC
    ''',
      [userId],
    );
  }

  // Instantly usable offline demonstration with posts by TWO students.
  // These are sample identities, never real online accounts.
  Future<Map<String, Object?>> startDemo() async {
    final db = await database;
    Future<int> findOrCreate(String name, String email) async {
      final rows = await db.query(
        'users',
        columns: ['id'],
        where: 'email = ?',
        whereArgs: [email],
      );
      if (rows.isNotEmpty) return rows.first['id'] as int;
      return register(name, email, 'demo1234');
    }

    final student = await findOrCreate(
      'Ayesha Student',
      'student@campusone.demo',
    );
    final helper = await findOrCreate('Ali Helper', 'helper@campusone.demo');
    final alreadySeeded = await db.query(
      'posts',
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [helper],
      limit: 1,
    );
    if (alreadySeeded.isEmpty) {
      await addPost(
        helper,
        'questions',
        'How do I prepare for the DSA exam?',
        'I need help understanding stacks and queues. Can someone explain?',
        'Data Structures',
      );
      await addPost(
        helper,
        'lost_found',
        'Lost: blue water bottle',
        'Lost near the main library. Please comment if you find it.',
        'Main library',
      );
      await addPost(
        helper,
        'notes',
        'DBMS: Normalization revision',
        '1NF: atomic values. 2NF: no partial dependency. 3NF: no transitive dependency.',
        'DBMS',
      );
      await addPost(
        helper,
        'marketplace',
        'Calculator for sale',
        'Used scientific calculator, fully working. Leave a comment if interested.',
        'Rs. 950',
      );
      await addPost(
        helper,
        'events',
        'Student coding workshop',
        'Join our introductory Dart workshop in Computer Lab 2.',
        'Friday, 2 PM - Lab 2',
      );
      await addPost(
        helper,
        'internships',
        'Junior Flutter internship',
        'Practice UI and local data handling for a small team.',
        'Demo Tech - Apply by 20 Nov',
      );
    }
    final myPosts = await db.query(
      'posts',
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [student],
      limit: 1,
    );
    if (myPosts.isEmpty) {
      await addPost(
        student,
        'questions',
        'Can somebody explain binary search?',
        'I understand linear search but not how the search range is reduced.',
        'Algorithms',
      );
      await addPost(
        student,
        'lost_found',
        'Found: university ID card',
        'I found an ID card beside the cafeteria. Contact me in the comments.',
        'Cafeteria',
      );
      await addClass(
        student,
        'Database Systems',
        'Monday',
        '09:00 - 10:30',
        'Room 204',
      );
      await addClass(
        student,
        'Algorithms',
        'Tuesday',
        '11:00 - 12:30',
        'Lab 2',
      );
    }
    return (await signIn('student@campusone.demo', 'demo1234'))!;
  }
}
