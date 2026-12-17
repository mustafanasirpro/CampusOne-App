import 'dart:convert';

import 'package:flutter/services.dart';

class ProjectCategory {
  const ProjectCategory({required this.name, required this.projects});

  final String name;
  final List<CampusProject> projects;

  static Future<List<ProjectCategory>> load() async {
    final source = await rootBundle.loadString('assets/projects.json');
    final entries = jsonDecode(source) as List<dynamic>;
    return entries
        .cast<Map<String, dynamic>>()
        .map((entry) {
          return ProjectCategory(
            name: entry['name'] as String,
            projects: (entry['projects'] as List<dynamic>)
                .cast<Map<String, dynamic>>()
                .map(CampusProject.fromJson)
                .toList(growable: false),
          );
        })
        .toList(growable: false);
  }
}

class CampusProject {
  const CampusProject._({
    required this.title,
    required this.description,
    required this.repository,
    required this.documentation,
  });

  factory CampusProject.fromJson(Map<String, dynamic> data) {
    final path = (data['repository'] as String).split('/');
    final docs = (data['documentation'] as String).split('/');
    return CampusProject._(
      title: data['title'] as String,
      description: data['description'] as String,
      repository: Uri(scheme: 'https', host: 'github.com', pathSegments: path),
      documentation: Uri(
        scheme: 'https',
        host: 'github.com',
        pathSegments: [...path, 'blob', 'HEAD', ...docs],
      ),
    );
  }

  final String title;
  final String description;
  final Uri repository;
  final Uri documentation;
}
