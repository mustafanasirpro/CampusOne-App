import 'package:material_ui/material_ui.dart';

import '../database_helper.dart';
import '../firebase_backend.dart';
import '../theme.dart';

class ProfileScreen extends StatelessWidget {
  final Map<String, Object?> user;
  final Future<void> Function() onLogout;
  const ProfileScreen({super.key, required this.user, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontSize: 25, fontFamily: 'serif', color: olive),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: olive,
              child: Icon(Icons.person, size: 42, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${user['name']}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          ),
          Text(
            '${user['email']}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: olive),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FutureBuilder<int>(
                future: DatabaseHelper.instance.countMyPosts(user['id'] as int),
                builder: (_, snapshot) => Column(
                  children: [
                    Text(
                      '${snapshot.data ?? 0}',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: wine,
                      ),
                    ),
                    const Text('My campus posts'),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Card(
            child: ListTile(
              leading: Icon(Icons.storage_outlined, color: wine),
              title: Text('Local SQLite database'),
              subtitle: Text(
                'Posts and attachments are stored on this device.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (FirebaseBackend.enabled)
            const Card(
              child: ListTile(
                leading: Icon(Icons.cloud_outlined),
                title: Text('Firebase account'),
                subtitle: Text(
                  'Your timetable is available on devices signed into this account.',
                ),
              ),
            ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
