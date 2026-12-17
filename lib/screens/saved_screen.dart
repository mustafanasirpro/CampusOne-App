import 'package:material_ui/material_ui.dart';

import '../database_helper.dart';
import '../categories.dart';
import 'post_detail_screen.dart';

// Shows real bookmarks, event RSVPs, internship saves and marketplace interest.
class SavedScreen extends StatefulWidget {
  final Map<String, Object?> user;
  const SavedScreen({super.key, required this.user});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late Future<List<Map<String, Object?>>> saved;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() => setState(() {
    saved = DatabaseHelper.instance.mySavedPosts(widget.user['id'] as int);
  });

  Future<void> open(Map<String, Object?> post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(
          category: post['category'] as String,
          post: post,
          user: widget.user,
        ),
      ),
    );
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Saved & RSVPs')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: saved,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No saved posts yet. Open a note, event, listing, '
                  'or internship and use its action button.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final post = snapshot.data![index];
              final category = getCategory(post['category'] as String);
              return Card(
                child: ListTile(
                  leading: Icon(category.icon),
                  title: Text(post['title'] as String),
                  subtitle: Text('${category.title} • ${post['action']}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(post),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
