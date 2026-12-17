import 'package:material_ui/material_ui.dart';

import '../categories.dart';
import '../database_helper.dart';
import '../theme.dart';
import 'campus_online_screen.dart';
import 'post_list_screen.dart';
import 'post_search_screen.dart';
import 'profile_screen.dart';
import 'projects_screen.dart';
import 'timetable_screen.dart';
import 'saved_screen.dart';
import 'post_form_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, Object?> user;
  final Future<void> Function() onLogout;
  const HomeScreen({super.key, required this.user, required this.onLogout});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedTab = 0;

  Future<void> openCategory(String category) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostListScreen(category: category, user: widget.user),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> createPost(String category) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PostFormScreen(
          category: category,
          userId: widget.user['id'] as int,
        ),
      ),
    );
    if (changed == true && mounted) setState(() {});
  }

  void openSaved() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SavedScreen(user: widget.user)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      dashboard(),
      PostListScreen(category: 'questions', user: widget.user, embedded: true),
      TimetableScreen(user: widget.user, embedded: true),
      const CampusOnlineScreen(),
      ProfileScreen(user: widget.user, onLogout: widget.onLogout),
    ];
    return Scaffold(
      body: SafeArea(child: pages[selectedTab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) => setState(() => selectedTab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.forum_outlined), label: 'Q&A'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Classes',
          ),
          NavigationDestination(icon: Icon(Icons.public), label: 'Campus'),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget dashboard() {
    final firstName = (widget.user['name'] as String).split(' ').first;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: olive,
              child: Icon(Icons.school_outlined, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $firstName',
                    style: const TextStyle(fontSize: 14, color: olive),
                  ),
                  const Text(
                    'CampusOne',
                    style: TextStyle(
                      fontSize: 30,
                      fontFamily: 'serif',
                      color: wine,
                    ),
                  ),
                ],
              ),
            ),
            Image.asset(
              'assets/logo.png',
              height: 46,
              width: 46,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Card(
          color: olive,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'A brighter campus day',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 25,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Notes, questions, events and more — all in one place.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: ListTile(
            leading: const Icon(Icons.folder_copy_outlined),
            title: const Text('Projects'),
            subtitle: const Text('Browse student projects by subject'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const ProjectsScreen()),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Solve a campus problem',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: olive,
          ),
        ),
        const SizedBox(height: 8),
        const Text('These buttons create real records in your local database.'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => createPost('questions'),
              icon: const Icon(Icons.help_outline),
              label: const Text('Ask a question'),
            ),
            OutlinedButton.icon(
              onPressed: () => createPost('lost_found'),
              icon: const Icon(Icons.search),
              label: const Text('Report lost item'),
            ),
            OutlinedButton.icon(
              onPressed: () => createPost('notes'),
              icon: const Icon(Icons.note_add_outlined),
              label: const Text('Share study notes'),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => PostSearchScreen(user: widget.user),
                ),
              ),
              icon: const Icon(Icons.manage_search),
              label: const Text('Search device posts'),
            ),
            OutlinedButton.icon(
              onPressed: openSaved,
              icon: const Icon(Icons.bookmark_border),
              label: const Text('My saved & RSVPs'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<Map<String, int>>(
          future: DatabaseHelper.instance.dashboardStats(),
          builder: (context, snap) {
            if (!snap.hasData) return const SizedBox.shrink();
            final count = snap.data!;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Local database: '
                  '${count['questions'] ?? 0} questions • '
                  '${count['notes'] ?? 0} notes • '
                  '${count['lost_found'] ?? 0} lost/found reports',
                  style: const TextStyle(color: olive),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        const Text(
          'Explore campus',
          style: TextStyle(fontSize: 24, fontFamily: 'serif', color: olive),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: categories.length,
          // Fixed tile height prevents bottom overflow on small phones.
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 230,
            mainAxisExtent: 172,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemBuilder: (_, index) {
            final item = categories[index];
            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => openCategory(item.key),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(item.icon, size: 28, color: wine),
                      const SizedBox(height: 15),
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.hint,
                        style: const TextStyle(fontSize: 11, color: olive),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => setState(() => selectedTab = 2),
          icon: const Icon(Icons.schedule),
          label: const Text('Open my timetable'),
        ),
      ],
    );
  }
}
