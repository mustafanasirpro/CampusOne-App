import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../project_catalog.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _search = TextEditingController();
  late final Future<List<ProjectCategory>> _catalog = ProjectCategory.load();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _updateSearch(String value) {
    setState(() => _query = value.trim().toLowerCase());
  }

  List<ProjectCategory> _matchingCategories(List<ProjectCategory> catalog) {
    if (_query.isEmpty) return catalog;
    final words = _query.split(RegExp(r'\s+'));
    final results = <ProjectCategory>[];
    for (final category in catalog) {
      final projects = category.projects
          .where((project) {
            final text =
                '${category.name} ${project.title} ${project.description}'
                    .toLowerCase();
            return words.every(text.contains);
          })
          .toList(growable: false);
      if (projects.isNotEmpty) {
        results.add(ProjectCategory(name: category.name, projects: projects));
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Projects')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: FutureBuilder(
            future: _catalog,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: Text('The project catalog could not be loaded.'),
                );
              }
              final categories = _matchingCategories(snapshot.data!);
              final projectCount = categories.fold(
                0,
                (total, category) => total + category.projects.length,
              );
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      controller: _search,
                      onChanged: _updateSearch,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: 'Search subjects or projects',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _search.clear();
                                  _updateSearch('');
                                },
                              ),
                      ),
                    ),
                  ),
                  if (categories.isEmpty)
                    const Expanded(
                      child: Center(child: Text('No matching projects.')),
                    )
                  else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$projectCount ${projectCount == 1 ? 'project' : 'projects'}'
                          ' across ${categories.length} '
                          '${categories.length == 1 ? 'subject' : 'subjects'}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final count = category.projects.length;
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.folder_outlined),
                              title: Text(category.name),
                              subtitle: Text(
                                '$count ${count == 1 ? 'project' : 'projects'}',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        _CategoryScreen(category: category),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CategoryScreen extends StatelessWidget {
  const _CategoryScreen({required this.category});

  final ProjectCategory category;

  Future<void> _open(BuildContext context, Uri uri, String message) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The platform may not have an available browser.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(category.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: category.projects.length,
            itemBuilder: (context, index) {
              final project = category.projects[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        project.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(project.description),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _open(
                              context,
                              project.repository,
                              'Could not open the project download.',
                            ),
                            icon: const Icon(Icons.download_outlined),
                            label: const Text('Download'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _open(
                              context,
                              project.documentation,
                              'Could not open the project documentation.',
                            ),
                            icon: const Icon(Icons.description_outlined),
                            label: const Text('Documentation'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
