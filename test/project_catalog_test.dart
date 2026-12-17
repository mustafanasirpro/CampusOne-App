import 'package:campusone_simple/project_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'bundled catalog has all requested subjects and project actions',
    () async {
      final categories = await ProjectCategory.load();
      final projects = categories
          .expand((category) => category.projects)
          .toList();

      expect(
        categories.map((category) => category.name).toSet(),
        hasLength(50),
      );
      expect(
        categories.every((category) => category.projects.isNotEmpty),
        isTrue,
      );
      expect(
        categories
            .firstWhere((category) => category.name.contains('(OOP)'))
            .projects,
        hasLength(4),
      );
      expect(
        categories
            .firstWhere((category) => category.name.contains('(MAD)'))
            .projects,
        hasLength(4),
      );
      expect(
        projects.map((project) => project.repository).toSet(),
        hasLength(56),
      );
      for (final project in projects) {
        expect(project.repository.scheme, 'https');
        expect(project.repository.host, 'github.com');
        expect(project.repository.pathSegments, hasLength(2));
        expect(project.documentation.host, 'github.com');
        expect(
          project.documentation.pathSegments.take(2),
          project.repository.pathSegments,
        );
        expect(project.documentation.pathSegments.skip(2).take(2), [
          'blob',
          'HEAD',
        ]);
      }
    },
  );
}
