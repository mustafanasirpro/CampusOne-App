import 'package:flutter/foundation.dart';

import 'package:image_picker/image_picker.dart';

import 'package:material_ui/material_ui.dart';

import '../categories.dart';
import '../database_helper.dart';
import '../post_images.dart';
import '../post_documents.dart';
import '../theme.dart';
import 'post_form_screen.dart';

// One screen handles questions, lost items, notes, events and listings.
class PostDetailScreen extends StatefulWidget {
  final String category;
  final Map<String, Object?> post;
  final Map<String, Object?> user;
  const PostDetailScreen(
      {super.key,
      required this.category,
      required this.post,
      required this.user});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final reply = TextEditingController();
  final picker = ImagePicker();
  XFile? replyImage;
  late Future<List<Map<String, Object?>>> replies;
  late String status;
  bool actionActive = false;
  int actionCount = 0;
  bool actionReady = false;
  bool busy = false;

  int get postId => widget.post['id'] as int;
  int get userId => widget.user['id'] as int;
  bool get owner => widget.post['user_id'] == userId;
  bool get closed => status == 'closed';
  // Students can discuss or ask follow-up questions on every campus post.
  bool get allowComments => true;

  @override
  void initState() {
    super.initState();
    status = widget.post['status'] as String? ?? 'open';
    replies = DatabaseHelper.instance.getReplies(postId);
    loadAction();
  }

  Future<void> loadAction() async {
    final key = actionKey(widget.category);
    if (key == null) {
      return;
    }
    try {
      final active =
          await DatabaseHelper.instance.hasAction(postId, userId, key);
      final count = await DatabaseHelper.instance.countActions(postId, key);
      if (mounted) {
        setState(() {
          actionActive = active;
          actionCount = count;
          actionReady = true;
        });
      }
    } catch (e) {
      if (mounted) showError(e);
    }
  }

  void refreshReplies() => setState(() {
        replies = DatabaseHelper.instance.getReplies(postId);
      });

  void showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Action failed: $error')),
    );
  }

  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> edit() async {
    final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PostFormScreen(
              category: widget.category, userId: userId, post: widget.post),
        ));
    if (changed == true && mounted) Navigator.pop(context, true);
  }

  Future<void> remove() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this post?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await DatabaseHelper.instance.deletePost(postId, userId);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(e);
    }
  }

  Future<void> changeStatus() async {
    setState(() => busy = true);
    try {
      final newStatus = closed ? 'open' : 'closed';
      await DatabaseHelper.instance.updateStatus(postId, userId, newStatus);
      if (mounted) setState(() => status = newStatus);
    } catch (e) {
      if (mounted) showError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> toggleAction() async {
    final key = actionKey(widget.category);
    if (key == null) {
      return;
    }
    setState(() => busy = true);
    try {
      final result =
          await DatabaseHelper.instance.toggleAction(postId, userId, key);
      final count = await DatabaseHelper.instance.countActions(postId, key);
      if (mounted) {
        setState(() {
          actionActive = result;
          actionCount = count;
        });
      }
    } catch (e) {
      if (mounted) showError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pickReplyPhoto(ImageSource source) async {
    try {
      final selected = await picker.pickImage(
          source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
      if (selected != null && mounted) setState(() => replyImage = selected);
    } catch (error) {
      if (mounted) showError(error);
    }
  }

  Future<void> addReply() async {
    if (reply.text.trim().isEmpty && replyImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Write a reply or add an image first.'),
      ));
      return;
    }
    setState(() => busy = true);
    String? copiedImage;
    try {
      if (replyImage != null) copiedImage = await PostImages.save(replyImage!);
      await DatabaseHelper.instance
          .addReply(postId, userId, reply.text, imagePath: copiedImage);
      reply.clear();
      if (mounted) setState(() => replyImage = null);
      refreshReplies();
    } catch (e) {
      if (copiedImage != null) {
        try {
          await PostImages.delete(copiedImage);
        } catch (_) {/* cleanup */}
      }
      if (mounted) showError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = getCategory(widget.category);
    final closeLabel = closingLabel(widget.category);
    final key = actionKey(widget.category);
    return Scaffold(
      appBar: AppBar(title: Text(info.title), actions: [
        if (owner) ...[
          IconButton(
              onPressed: edit,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit my post'),
          IconButton(
              onPressed: remove,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete my post'),
        ],
      ]),
      body: Center(
          child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(widget.post['title'] as String,
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'serif',
                    color: wine)),
            const SizedBox(height: 8),
            Text('Posted by ${widget.post['author']}',
                style: const TextStyle(color: olive)),
            const SizedBox(height: 14),
            if ((widget.post['extra'] as String).isNotEmpty) ...[
              Text(widget.post['extra'] as String,
                  style: const TextStyle(color: olive)),
              const SizedBox(height: 8),
            ],
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (closeLabel != null)
                Chip(
                    label: Text(closed ? closeLabel : 'Open'),
                    avatar: Icon(
                        closed ? Icons.check_circle : Icons.info_outline,
                        size: 18,
                        color: closed ? Colors.green : wine)),
            ]),
            if ((widget.post['image_path'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: PostPhoto(
                  path: widget.post['image_path'] as String,
                  height: 260,
                  fit: BoxFit.contain,
                ),
              ),
            ],
            if ((widget.post['pdf_path'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              PostPdfButton(
                path: widget.post['pdf_path'] as String,
                name: widget.post['pdf_name'] as String? ?? 'Attached PDF',
              ),
            ],
            const SizedBox(height: 16),
            SelectableText(widget.post['details'] as String,
                style: const TextStyle(fontSize: 16, height: 1.5)),
            const SizedBox(height: 24),
            if (owner && closeLabel != null)
              FilledButton.icon(
                onPressed: busy ? null : changeStatus,
                icon: Icon(closed ? Icons.refresh : Icons.check_circle_outline),
                label: Text(closed ? 'Reopen post' : 'Mark as $closeLabel'),
              ),
            if (key != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: busy || !actionReady || closed ? null : toggleAction,
                icon: Icon(actionActive
                    ? Icons.check_circle
                    : Icons.add_circle_outline),
                label: Text(
                    '${actionText(widget.category, actionActive)} ($actionCount)'),
              ),
              if (widget.category == 'internships')
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                      'Saving is a personal shortlist, not an actual job application.',
                      style: TextStyle(fontSize: 12, color: olive)),
                ),
              if (widget.category == 'marketplace')
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                      'Express interest and use comments to discuss locally. No payments.',
                      style: TextStyle(fontSize: 12, color: olive)),
                ),
            ],
            if (allowComments) ...[
              const SizedBox(height: 24),
              const Divider(),
              Text(widget.category == 'questions' ? 'Answers' : 'Comments',
                  style: const TextStyle(
                      fontSize: 23, color: olive, fontFamily: 'serif')),
              const SizedBox(height: 12),
              FutureBuilder<List<Map<String, Object?>>>(
                future: replies,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.data!.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(widget.category == 'questions'
                          ? 'No answers yet. Help this student!'
                          : 'No comments yet. Add a helpful response!'),
                    );
                  }
                  return Column(
                      children: snapshot.data!.map((answer) {
                    final photo = answer['image_path'] as String?;
                    return Card(
                        child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('By ${answer['author']}',
                              style:
                                  const TextStyle(color: olive, fontSize: 12)),
                          if ((answer['message'] as String).isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(answer['message'] as String),
                          ],
                          if (photo != null && photo.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: PostPhoto(
                                    path: photo,
                                    height: 180,
                                    fit: BoxFit.contain)),
                          ],
                        ],
                      ),
                    ));
                  }).toList());
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: reply,
                maxLines: 2,
                decoration: InputDecoration(
                    labelText: widget.category == 'questions'
                        ? 'Write an answer'
                        : 'Write a helpful comment'),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                OutlinedButton.icon(
                  onPressed: busy || closed
                      ? null
                      : () => pickReplyPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Add image'),
                ),
                if (!kIsWeb)
                  OutlinedButton.icon(
                    onPressed: busy || closed
                        ? null
                        : () => pickReplyPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Camera'),
                  ),
              ]),
              if (replyImage != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: PostPhoto(
                        picked: replyImage, height: 170, fit: BoxFit.contain)),
                Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed:
                          busy ? null : () => setState(() => replyImage = null),
                      icon: const Icon(Icons.close),
                      label: const Text('Remove image'),
                    )),
              ],
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: busy || closed ? null : addReply,
                icon: const Icon(Icons.send),
                label: Text(widget.category == 'questions'
                    ? 'Post answer'
                    : 'Post comment'),
              ),
              if (closed)
                const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child:
                        Text('This post is closed. The owner can reopen it.')),
            ],
          ],
        ),
      )),
    );
  }
}
