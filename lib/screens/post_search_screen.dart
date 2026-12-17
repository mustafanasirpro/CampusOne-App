import 'package:material_ui/material_ui.dart';

import '../categories.dart';
import '../database_helper.dart';
import 'post_detail_screen.dart';

class PostSearchScreen extends StatefulWidget {
  const PostSearchScreen({super.key, required this.user});

  final Map<String, Object?> user;

  @override
  State<PostSearchScreen> createState() => _PostSearchScreenState();
}

class _PostSearchScreenState extends State<PostSearchScreen> {
  final query = TextEditingController();
  Future<List<Map<String, Object?>>>? results;

  void search() {
    final term = query.text.trim();
    setState(() {
      results = term.isEmpty
          ? null
          : DatabaseHelper.instance.getPosts(null, search: term);
    });
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search device posts')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => search(),
              decoration: InputDecoration(
                labelText: 'Search all categories',
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: search,
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
          ),
          if (results != null)
            Expanded(
              child: FutureBuilder(
                future: results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                        child: TextButton(
                      onPressed: search,
                      child: const Text('Retry search'),
                    ));
                  }
                  final posts = snapshot.data!;
                  if (posts.isEmpty) {
                    return const Center(child: Text('No matching posts.'));
                  }
                  return ListView.builder(
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      final post = posts[index];
                      final key = post['category'] as String;
                      final category =
                          categories.firstWhere((item) => item.key == key);
                      return ListTile(
                        leading: Icon(category.icon),
                        title: Text(post['title'] as String),
                        subtitle: Text(category.title),
                        onTap: () async {
                          await Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PostDetailScreen(
                                  category: key,
                                  post: post,
                                  user: widget.user,
                                ),
                              ));
                          if (mounted) search();
                        },
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
