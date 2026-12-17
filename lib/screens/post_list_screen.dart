import 'package:material_ui/material_ui.dart';

import '../categories.dart';
import '../database_helper.dart';
import '../post_images.dart';
import '../theme.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';

// One list for Notes, Q&A, Marketplace, Lost & Found, Events and Internships.
class PostListScreen extends StatefulWidget {
  final String category;
  final Map<String, Object?> user;
  final bool embedded;

  const PostListScreen(
      {super.key,
      required this.category,
      required this.user,
      this.embedded = false});

  @override
  State<PostListScreen> createState() => _PostListScreenState();
}

class _PostListScreenState extends State<PostListScreen> {
  final searchController = TextEditingController();
  late Future<List<Map<String, Object?>>> posts;

  @override
  void initState() {
    super.initState();
    refreshPosts();
  }

  void refreshPosts() {
    posts = DatabaseHelper.instance
        .getPosts(widget.category, search: searchController.text);
  }

  void refresh() => setState(refreshPosts);

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PostFormScreen(
              category: widget.category, userId: widget.user['id'] as int),
        ));
    if (changed == true && mounted) refresh();
  }

  Future<void> view(Map<String, Object?> post) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PostDetailScreen(
              category: widget.category, post: post, user: widget.user),
        ));
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final info = getCategory(widget.category);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Text(info.title,
            style: const TextStyle(
                fontFamily: 'serif', fontSize: 24, color: olive)),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: TextField(
            controller: searchController,
            onChanged: (_) => refresh(),
            decoration: const InputDecoration(
              hintText: 'Search posts',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
          future: posts,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Database error: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = snapshot.data!;
            if (items.isEmpty) {
              return Center(
                  child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('No posts here yet. Tap + to add one.',
                    textAlign: TextAlign.center),
              ));
            }
            return RefreshIndicator(
              onRefresh: () async {
                refresh();
                await posts;
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final post = items[index];
                  final imagePath = post['image_path'] as String?;
                  final hasPdf =
                      (post['pdf_path'] as String?)?.isNotEmpty == true;
                  final statusLabel = closingLabel(widget.category);
                  final isClosed = post['status'] == 'closed';
                  return Center(
                      child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => view(post),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (imagePath != null && imagePath.isNotEmpty)
                              PostPhoto(path: imagePath, height: 190),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Icon(info.icon, color: wine, size: 25),
                                    const SizedBox(width: 10),
                                    Expanded(
                                        child: Text(post['title'] as String,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w600))),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.chevron_right, size: 20),
                                  ]),
                                  if ((post['details'] as String)
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(post['details'] as String,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis),
                                  ],
                                  const SizedBox(height: 8),
                                  Text('By ${post['author']}',
                                      style: const TextStyle(
                                          fontSize: 12, color: olive)),
                                  const SizedBox(height: 6),
                                  if ((post['extra'] as String).isNotEmpty) ...[
                                    Text(post['extra'] as String,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: olive)),
                                    const SizedBox(height: 6),
                                  ],
                                  Wrap(spacing: 6, runSpacing: 4, children: [
                                    if (hasPdf)
                                      const Chip(
                                          avatar: Icon(Icons.picture_as_pdf,
                                              size: 18, color: Colors.red),
                                          label: Text('PDF attached')),
                                    if (statusLabel != null)
                                      Chip(
                                          label: Text(
                                              isClosed ? statusLabel : 'Open'),
                                          avatar: Icon(
                                              isClosed
                                                  ? Icons.check_circle
                                                  : Icons.info_outline,
                                              size: 18)),
                                  ]),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ));
                },
              ),
            );
          },
        )),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        backgroundColor: wine,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(widget.category == 'questions'
            ? 'Ask question'
            : widget.category == 'lost_found'
                ? 'Report item'
                : widget.category == 'notes'
                    ? 'Share note'
                    : 'Add post'),
      ),
    );
  }
}
