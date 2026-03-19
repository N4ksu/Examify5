import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../teacher_essentials/data/teacher_essentials_service.dart';
import '../../teacher_essentials/models/assessment_template.dart';
import '../../../core/api/api_client.dart';
import '../../classroom/providers/course_outcomes_provider.dart';

class CreateAssessmentScreen extends ConsumerStatefulWidget {
  final String classroomId;
  const CreateAssessmentScreen({super.key, required this.classroomId});

  @override
  ConsumerState<CreateAssessmentScreen> createState() =>
      _CreateAssessmentScreenState();
}

class _CreateAssessmentScreenState
    extends ConsumerState<CreateAssessmentScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _timeLimitController = TextEditingController(text: '60');
  String _type = 'exam';
  AssessmentTemplate? _selectedTemplate;
  bool _isSaving = false;
  List<TemplateQuestion> _editableQuestions = [];
  final Map<int, int?> _selectedCourseOutcomes = {};

  void _applyTemplate(
    AssessmentTemplate template, {
    bool isFromDropdown = false,
  }) {
    setState(() {
      if (isFromDropdown) {
        _selectedTemplate = template;
      } else {
        _selectedTemplate = null;
      }
      _titleController.text = template.title;
      _descriptionController.text = template.description;
      _type = template.type;
      _timeLimitController.text = template.timeLimitMinutes.toString();
      _editableQuestions = List<TemplateQuestion>.from(template.questions);
      _selectedCourseOutcomes.clear();
    });
  }

  Future<void> _uploadMcqFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'pdf', 'doc', 'docx'],
    );

    if (result == null || result.files.single.path == null) return;

    final file = File(result.files.single.path!);

    try {
      final dio = ref.read(apiClientProvider);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path),
        'type': _type,
        'time_limit_minutes': int.tryParse(_timeLimitController.text) ?? 60,
      });

      final response = await dio.post(
        '/assessment-templates/upload-mcq',
        data: formData,
      );

      final template = AssessmentTemplate.fromJson(
        response.data as Map<String, dynamic>,
      );
      _applyTemplate(template);
    } on DioException catch (e) {
      if (!mounted) return;
      String msg = 'Failed to parse MCQ file';
      if (e.response != null && e.response?.data is Map) {
        final data = e.response?.data as Map;
        if (data.containsKey('message')) {
          msg = data['message'].toString();
        }
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to parse MCQ file: $e')));
    }
  }

  Future<void> _save() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a title'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_editableQuestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please add at least one question (or upload a valid MCQ file)',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final dio = ref.read(apiClientProvider);
      final questions = _editableQuestions.asMap().entries.map(
        (entry) {
          final qIndex = entry.key;
          final q = entry.value;
          return {
            'body': q.body,
            'type': q.type,
            'points': q.points,
            'course_outcome_id': _selectedCourseOutcomes[qIndex],
            'options': q.options
                .map((o) => {'body': o.body, 'is_correct': o.isCorrect})
                .toList(),
          };
        },
      ).toList();

      await dio.post(
        '/classrooms/${widget.classroomId}/assessments',
        data: {
          'title': _titleController.text,
          'description': _descriptionController.text,
          'type': _type,
          'time_limit_minutes': int.tryParse(_timeLimitController.text) ?? 60,
          'is_published': true,
          'questions': questions,
        },
      );

      if (mounted) {
        ref.invalidate(assessmentsProvider(int.parse(widget.classroomId)));
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Assessment created successfully')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        String msg = 'Failed to create assessment';
        if (e.response != null && e.response?.data is Map) {
          final data = e.response?.data as Map;
          if (data.containsKey('errors')) {
            final errors = data['errors'] as Map;
            msg = errors.values.first.first.toString();
          } else if (data.containsKey('message')) {
            msg = data['message'].toString();
          }
        }
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create assessment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final templatesAsync = ref.watch(assessmentTemplatesProvider);
    final outcomesAsync = ref.watch(courseOutcomesProvider(int.parse(widget.classroomId)));

    return Scaffold(
      appBar: AppBar(title: const Text('Create Assessment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            templatesAsync.when(
              data: (templates) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Start from',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<AssessmentTemplate>(
                          value: _selectedTemplate,
                          hint: const Text('Built-in template'),
                          isExpanded: true,
                          items: templates
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(t.title),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null)
                              _applyTemplate(val, isFromDropdown: true);
                          },
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _uploadMcqFile,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Upload MCQ file'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 24),
                ],
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, s) => Text('Error loading templates: $e'),
            ),
            AppTextField(
              controller: _titleController,
              label: 'Assessment Title',
              hint: 'e.g. Midterm Physics',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _descriptionController,
              label: 'Description (Optional)',
              hint: 'Enter instructions or details',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [
                DropdownMenuItem(value: 'exam', child: Text('Exam')),
                DropdownMenuItem(value: 'quiz', child: Text('Quiz')),
                DropdownMenuItem(value: 'activity', child: Text('Activity')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _type = val);
              },
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _timeLimitController,
              label: 'Time Limit (Minutes)',
              keyboardType: TextInputType.number,
            ),
            if (_editableQuestions.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Questions (${_editableQuestions.length})',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  children: List.generate(_editableQuestions.length, (index) {
                    final q = _editableQuestions[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            initialValue: q.body,
                            decoration: InputDecoration(
                              labelText: 'Question ${index + 1}',
                            ),
                            onChanged: (val) {
                              setState(() {
                                _editableQuestions[index] = q.copyWith(
                                  body: val,
                                );
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          outcomesAsync.when(
                            data: (outcomes) {
                              if (outcomes.isEmpty) return const SizedBox.shrink();
                              return DropdownButtonFormField<int>(
                                value: _selectedCourseOutcomes[index],
                                decoration: InputDecoration(
                                  labelText: 'Course Outcome',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                                items: [
                                  const DropdownMenuItem<int>(value: null, child: Text('None')),
                                  ...outcomes.map((co) => DropdownMenuItem(
                                    value: co.id,
                                    child: Text(co.code),
                                  )),
                                ],
                                onChanged: (val) {
                                  setState(() => _selectedCourseOutcomes[index] = val);
                                },
                              );
                            },
                            loading: () => const LinearProgressIndicator(),
                            error: (_, __) => const Text('Failed to load outcomes'),
                          ),
                          const SizedBox(height: 16),
                          Column(
                            children: List.generate(q.options.length, (i) {
                              final opt = q.options[i];
                              return Row(
                                children: [
                                  Radio<int>(
                                    value: i,
                                    groupValue: q.options.indexWhere(
                                      (o) => o.isCorrect,
                                    ),
                                    onChanged: (val) {
                                      if (val == null) return;
                                      setState(() {
                                        final updatedOptions = q.options
                                            .asMap()
                                            .entries
                                            .map((e) {
                                              return e.key == val
                                                  ? e.value.copyWith(
                                                      isCorrect: true,
                                                    )
                                                  : e.value.copyWith(
                                                      isCorrect: false,
                                                    );
                                            })
                                            .toList();
                                        _editableQuestions[index] = q.copyWith(
                                          options: updatedOptions,
                                        );
                                      });
                                    },
                                  ),
                                  Expanded(
                                    child: TextFormField(
                                      initialValue: opt.body,
                                      decoration: const InputDecoration(
                                        labelText: 'Option',
                                      ),
                                      onChanged: (val) {
                                        setState(() {
                                          final updated = q.options.toList(
                                            growable: true,
                                          );
                                          updated[i] = opt.copyWith(body: val);
                                          _editableQuestions[index] = q
                                              .copyWith(options: updated);
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
            const SizedBox(height: 32),
            AppButton(
              text: 'Save Assessment',
              onPressed: _isSaving ? null : () => _save(),
              isLoading: _isSaving,
            ),
          ],
        ),
      ),
    );
  }
}
