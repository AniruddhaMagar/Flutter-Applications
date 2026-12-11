import 'package:material_ui/material_ui.dart';

/// Fixed v1.0 categories (PRD Section 4.2 & FR-SC-2).
class TaskCategory {
  const TaskCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final bool isCustom;

  static const personal = TaskCategory(
    id: 'personal',
    name: 'Personal',
    icon: Icons.person_outline_rounded,
    color: Color(0xFF6366F1),
  );

  static const study = TaskCategory(
    id: 'study',
    name: 'Study',
    icon: Icons.menu_book_rounded,
    color: Color(0xFF0EA5E9),
  );

  static const work = TaskCategory(
    id: 'work',
    name: 'Work',
    icon: Icons.work_outline_rounded,
    color: Color(0xFF8B5CF6),
  );

  static const healthFitness = TaskCategory(
    id: 'health_fitness',
    name: 'Health & Fitness',
    icon: Icons.fitness_center_rounded,
    color: Color(0xFF10B981),
  );

  static const household = TaskCategory(
    id: 'household',
    name: 'Household',
    icon: Icons.home_outlined,
    color: Color(0xFFF59E0B),
  );

  static const other = TaskCategory(
    id: 'other',
    name: 'Other',
    icon: Icons.category_outlined,
    color: Color(0xFF64748B),
  );

  static const List<TaskCategory> builtIn = [
    personal,
    study,
    work,
    healthFitness,
    household,
    other,
  ];

  static TaskCategory byId(String id) {
    return builtIn.firstWhere(
      (c) => c.id == id,
      orElse: () => other,
    );
  }
}
