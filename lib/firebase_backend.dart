import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseBackend {
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');

  static bool get enabled => projectId.isNotEmpty;
  static FirebaseAuth get auth => FirebaseAuth.instance;

  static Future<void> initialize() async {
    if (!enabled || Firebase.apps.isNotEmpty) return;
    if (_apiKey.isEmpty || _appId.isEmpty || _senderId.isEmpty) {
      throw StateError('Complete the CampusOne Firebase configuration.');
    }
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _senderId,
        projectId: projectId,
        authDomain: _authDomain.isEmpty ? null : _authDomain,
      ),
    );
  }

  static CollectionReference<Map<String, dynamic>> get _classes {
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to access your timetable.');
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('timetable');
  }

  static Future<List<Map<String, Object?>>> getClasses() async {
    final snapshot =
        await _classes.orderBy('created_at', descending: true).get();
    return snapshot.docs
        .map((doc) => <String, Object?>{
              ...doc.data(),
              'id': doc.id,
            })
        .toList();
  }

  static Future<void> addClass(
      String subject, String day, String time, String room) async {
    final slot = base64Url.encode(utf8.encode('$day\n$time'));
    final document = _classes.doc(slot);
    await document.firestore.runTransaction((transaction) async {
      if ((await transaction.get(document)).exists) {
        throw StateError('You already have a class at this day and time.');
      }
      transaction.set(document, {
        'subject': subject,
        'day': day,
        'time': time,
        'room': room,
        'created_at': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> deleteClass(String id) => _classes.doc(id).delete();
}
