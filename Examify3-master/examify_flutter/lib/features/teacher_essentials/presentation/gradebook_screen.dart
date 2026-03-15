import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/teacher_essentials_service.dart';
import '../models/gradebook_entry.dart';

class GradebookScreen extends ConsumerWidget {
  final int classroomId;

  const GradebookScreen({super.key, required this.classroomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gradebookAsync = ref.watch(gradebookProvider(classroomId));

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF6E4CF5),
        foregroundColor: Colors.white,
        title: const Text(
          'Classroom Gradebook',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: gradebookAsync.when(
        data: (entries) => _buildTable(context, entries),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildTable(BuildContext context, List<GradebookEntry> entries) {
    if (entries.isEmpty) {
      return const Center(child: Text('No students enrolled in this class.'));
    }

    final assessmentTitles = entries.expand((e) => e.scores.keys).toSet().toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD8E3EF)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF223B6A).withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'Student Scores',
                style: TextStyle(
                  color: Color(0xFF2F3E58),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      const Color(0xFFF3F8FD),
                    ),
                    columns: [
                      const DataColumn(label: Text('Student ID')),
                      const DataColumn(label: Text('Name')),
                      const DataColumn(label: Text('Section')),
                      ...assessmentTitles
                          .map((title) => DataColumn(label: Text(title))),
                      const DataColumn(label: Text('Calculated Grade')),
                    ],
                    rows: entries
                        .map((entry) => _buildDataRow(entry, assessmentTitles))
                        .toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  DataRow _buildDataRow(GradebookEntry entry, List<String> assessmentTitles) {
    return DataRow(
      cells: [
        DataCell(Text(entry.studentId ?? 'N/A')),
        DataCell(Text(entry.name)),
        DataCell(Text(entry.section ?? 'N/A')),
        ...assessmentTitles.map((title) {
          final score = entry.scores[title];
          return DataCell(Text(score?.toString() ?? '0.0'));
        }),
        DataCell(
          Text(
            entry.calculatedGrade.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
