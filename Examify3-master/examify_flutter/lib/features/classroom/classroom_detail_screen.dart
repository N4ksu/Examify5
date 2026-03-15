import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'stream_tab.dart';
import 'assessments_tab.dart';
import 'people_tab.dart';
import '../teacher_essentials/presentation/gradebook_screen.dart';
import '../teacher_essentials/presentation/bulk_upload_screen.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/classroom_provider.dart';

class ClassroomDetailScreen extends ConsumerWidget {
  final String id;
  const ClassroomDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final isTeacher = user?.role.name == 'teacher';
    final classroomAsync = ref.watch(classroomDetailProvider(id));

    return DefaultTabController(
      length: isTeacher ? 5 : 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F6FB),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF6E4CF5),
          foregroundColor: Colors.white,
          titleSpacing: 0,
          title: classroomAsync.when(
            data: (classroom) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/cite_logo.png',
                      height: 34,
                    ),
                    const SizedBox(width: 8),
                    Image.asset(
                      'assets/jmc_logo.png',
                      height: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            classroom.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                            ),
                          ),
                          if ((classroom.description ?? '').isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                classroom.description!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.88),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            loading: () => const Text(
              'Classroom',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            error: (_, __) => const Text(
              'Classroom',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.videocam_outlined),
              onPressed: () => context.push('/classroom/$id/meet-prep'),
            ),
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () {},
            ),
            const SizedBox(width: 6),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(78),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              decoration: const BoxDecoration(
                color: Color(0xFFF1F6FB),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: TabBar(
                isScrollable: isTeacher,
                labelColor: const Color(0xFF2A3954),
                unselectedLabelColor: const Color(0xFF7B8BA4),
                labelStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
                tabAlignment: isTeacher ? TabAlignment.start : TabAlignment.fill,
                padding: EdgeInsets.zero,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF64748B).withOpacity(0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                dividerColor: Colors.transparent,
                tabs: [
                  const Tab(text: 'Stream'),
                  const Tab(text: 'Classwork'),
                  const Tab(text: 'People'),
                  if (isTeacher) ...[
                    const Tab(text: 'Gradebook'),
                    const Tab(text: 'Import Students'),
                  ],
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            StreamTab(classroomId: id),
            AssessmentsTab(classroomId: id),
            PeopleTab(classroomId: id),
            if (isTeacher) ...[
              GradebookScreen(classroomId: int.parse(id)),
              BulkUploadScreen(classroomId: int.parse(id)),
            ],
          ],
        ),
      ),
    );
  }
}
