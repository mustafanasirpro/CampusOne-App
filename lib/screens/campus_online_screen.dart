import 'package:material_ui/material_ui.dart';

import '../campus_workspace/workspace.dart';

class CampusOnlineScreen extends StatelessWidget {
  const CampusOnlineScreen({super.key});

  static const sections = [
    ('Tutor', '/tutor', Icons.psychology_outlined),
    ('Learn Lab', '/learn-lab', Icons.terminal),
    ('Class schedule', '/schedule', Icons.table_chart_outlined),
    ('Dashboard', '/dashboard', Icons.dashboard_outlined),
    ('Sign in to campus services', '/login', Icons.login),
    ('Create a campus account', '/signup', Icons.person_add_outlined),
    ('Reset campus password', '/forgot-password', Icons.lock_reset),
    ('Search campus', '/search', Icons.search),
    ('Study notes and past papers', '/notes', Icons.menu_book_outlined),
    ('Discussions and accepted answers', '/discussions', Icons.forum_outlined),
    ('Lost and found', '/lost-found', Icons.manage_search_outlined),
    (
      'My lost-and-found claims',
      '/lost-found/claims',
      Icons.assignment_outlined,
    ),
    ('Marketplace', '/marketplace', Icons.storefront_outlined),
    ('Events and registration', '/events', Icons.event_outlined),
    ('Internships', '/internships', Icons.work_outline),
    ('Notifications', '/notifications', Icons.notifications_outlined),
    ('Class timetable', '/class-schedule', Icons.calendar_month_outlined),
    ('Personal timetable', '/timetable', Icons.schedule),
    (
      'Instructor timetable',
      '/instructor-timetable',
      Icons.co_present_outlined,
    ),
    ('Leaderboard, XP and badges', '/leaderboard', Icons.emoji_events_outlined),
    ('Learn lab', '/learn', Icons.code),
    ('AI study assistant', '/ai', Icons.auto_awesome_outlined),
    ('AI tutor', '/ai/tutor', Icons.school_outlined),
    ('Profile and activity', '/profile', Icons.person_outline),
    ('Settings and preferences', '/settings', Icons.settings_outlined),
    ('Admin and moderation', '/admin', Icons.admin_panel_settings_outlined),
    ('AURA timetable workbench', '/admin/aura', Icons.view_timeline_outlined),
  ];

  static void open(BuildContext context, String label, String path) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(label)),
          body: CampusWorkspace(path: path),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Workspace')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final (label, path, icon) in sections)
                ListTile(
                  leading: Icon(icon),
                  title: Text(label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(context, label, path),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
