import 'package:material_ui/material_ui.dart';

import '../database_helper.dart';
import '../theme.dart';

class TimetableScreen extends StatefulWidget {
  final Map<String, Object?> user;
  final bool embedded;
  const TimetableScreen({super.key, required this.user, this.embedded = false});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  late Future<List<Map<String, Object?>>> classes;

  @override
  void initState() {
    super.initState();
    classes = DatabaseHelper.instance.getClasses(widget.user['id'] as int);
  }

  void refresh() => setState(() {
    classes = DatabaseHelper.instance.getClasses(widget.user['id'] as int);
  });

  Future<void> addClass() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddClassScreen(userId: widget.user['id'] as int),
      ),
    );
    if (mounted && changed == true) refresh();
  }

  Future<void> remove(Object id) async {
    try {
      await DatabaseHelper.instance.deleteClass(id, widget.user['id'] as int);
      if (mounted) refresh();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete class. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        actions: [
          IconButton(
            onPressed: refresh,
            tooltip: 'Refresh timetable',
            icon: const Icon(Icons.refresh),
          ),
        ],
        title: const Text(
          'My Timetable',
          style: TextStyle(fontFamily: 'serif', fontSize: 25, color: olive),
        ),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: classes,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: refresh,
                  child: const Text('Could not load timetable. Retry'),
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return const Center(child: Text('No classes added yet. Tap +.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 84),
            itemCount: items.length,
            itemBuilder: (_, index) {
              final item = items[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: wine),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['subject'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('${item['day']}  •  ${item['time']}'),
                            Text('Room: ${item['room']}'),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => remove(item['id']!),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Delete class',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addClass,
        backgroundColor: wine,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add class'),
      ),
    );
  }
}

class AddClassScreen extends StatefulWidget {
  final int userId;
  const AddClassScreen({super.key, required this.userId});

  @override
  State<AddClassScreen> createState() => _AddClassScreenState();
}

class _AddClassScreenState extends State<AddClassScreen> {
  final formKey = GlobalKey<FormState>();
  final subject = TextEditingController();
  final time = TextEditingController();
  final room = TextEditingController();
  String day = 'Monday';
  bool saving = false;

  @override
  void dispose() {
    subject.dispose();
    time.dispose();
    room.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await DatabaseHelper.instance.addClass(
        widget.userId,
        subject.text,
        day,
        time.text,
        room.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save class: $e')));
      }
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add class')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: subject,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Subject name'),
                validator: requiredField,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: day,
                decoration: const InputDecoration(labelText: 'Day'),
                items:
                    const [
                          'Monday',
                          'Tuesday',
                          'Wednesday',
                          'Thursday',
                          'Friday',
                          'Saturday',
                        ]
                        .map(
                          (name) =>
                              DropdownMenuItem(value: name, child: Text(name)),
                        )
                        .toList(),
                onChanged: (value) => setState(() => day = value ?? day),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: time,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Time (e.g. 09:00 - 10:30)',
                ),
                validator: requiredField,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: room,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Room'),
                validator: requiredField,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: saving ? null : save,
                child: Text(saving ? 'Saving...' : 'Save class'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? requiredField(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Required field' : null;
}
