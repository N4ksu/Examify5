import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:intl/intl.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/providers/classroom_provider.dart';
import '../../shared/models/classroom.dart';
import '../../shared/models/announcement.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_button.dart';

class StreamTab extends ConsumerWidget {
  final String classroomId;
  const StreamTab({super.key, required this.classroomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final isTeacher = user?.role.name == 'teacher';

    final classroomAsync = ref.watch(classroomDetailProvider(classroomId));
    final announcementsAsync = ref.watch(announcementsProvider(classroomId));

    return Scaffold(
      backgroundColor: const Color(0xFFF1F6FB),
      body: classroomAsync.when(
        data: (classroom) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // Banner Section
              _buildBanner(context, classroom, isTeacher, ref),
              const SizedBox(height: 24),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column: Meet & Upcoming (Desktop/Tablet)
                  if (MediaQuery.of(context).size.width > 800)
                    SizedBox(
                      width: 200,
                      child: Column(
                        children: [
                          if (isTeacher) ...[
                            _buildClassCodeCard(context, classroom),
                            const SizedBox(height: 16),
                          ],
                          _buildUpcomingCard(context),
                        ],
                      ),
                    ),

                  const SizedBox(width: 24),

                  // Right Column: Announcements
                  Expanded(
                    child: Column(
                      children: [
                        _buildAnnouncementInput(context, isTeacher, ref),
                        const SizedBox(height: 16),
                        announcementsAsync.when(
                          data: (announcements) => _buildAnnouncementList(
                            context,
                            isTeacher,
                            announcements,
                            ref,
                          ),
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (err, stack) =>
                              Center(child: Text('Error: $err')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildBanner(
    BuildContext context,
    Classroom classroom,
    bool isTeacher,
    WidgetRef ref,
  ) {
    return Container(
      width: double.infinity,
      height: 240,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF6D4BF3),
            Color(0xFF49A5FF),
            Color(0xFFE7C6FF),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF233B67).withOpacity(0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.20),
                  Colors.transparent,
                  Colors.white.withOpacity(0.10),
                ],
              ),
            ),
          ),
          Positioned(
            right: -30,
            top: -20,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.14),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  classroom.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 32,
                  ),
                ),
                if (classroom.description != null)
                  Text(
                    classroom.description!,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.92),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          if (isTeacher)
            Positioned(
              bottom: 16,
              right: 16,
              child: ElevatedButton.icon(
                onPressed: () =>
                    _showEditClassroomDialog(context, classroom, ref),
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Customize'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2C3A56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildClassCodeCard(BuildContext context, Classroom classroom) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Class code',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                classroom.joinCode,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFF6E4CF5),
                  fontSize: 22,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.fullscreen, size: 20),
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditClassroomDialog(
    BuildContext context,
    Classroom classroom,
    WidgetRef ref,
  ) {
    final nameController = TextEditingController(text: classroom.name);
    final descController = TextEditingController(text: classroom.description);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Classroom Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameController, label: 'Classroom Name'),
            const SizedBox(height: 16),
            AppTextField(
              controller: descController,
              label: 'Schedule/Description',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          AppButton(
            text: 'Save',
            onPressed: () async {
              try {
                await ClassroomActions(ref).updateClassroom(
                  classroom.id,
                  nameController.text,
                  descController.text,
                );
                Navigator.pop(context);
                ref.invalidate(classroomDetailProvider(classroomId));
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to update classroom: $e')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingCard(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upcoming',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: const Color(0xFF2D3D57),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Woohoo, no work due soon!',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: () {}, child: const Text('View all')),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementInput(
    BuildContext context,
    bool isTeacher,
    WidgetRef ref,
  ) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFE5ECF6),
            child: Icon(
              Icons.person,
              color: Color(0xFF5F708A),
              size: 18,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              isTeacher
                  ? 'Announce something to your class'
                  : 'Communicate with your class',
              style: const TextStyle(
                color: Color(0xFF5F708A),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(Icons.sync, color: Colors.grey, size: 20),
        ],
      ),
      onTap: () => _showPostAnnouncementDialog(context, isTeacher, ref),
    );
  }

  void _showPostAnnouncementDialog(
    BuildContext context,
    bool isTeacher,
    WidgetRef ref, {
    Announcement? announcement,
  }) {
    final titleController = TextEditingController(
      text: announcement != null ? 'Update' : '',
    );
    final bodyController = TextEditingController(
      text: announcement?.body ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          announcement != null
              ? 'Edit Announcement'
              : (isTeacher ? 'Post Announcement' : 'Write a comment'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isTeacher)
              AppTextField(
                controller: titleController,
                label: 'Title',
                hint: 'e.g. Important Update',
              ),
            const SizedBox(height: 16),
            AppTextField(
              controller: bodyController,
              label: 'Message',
              hint: 'What\'s on your mind?',
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          AppButton(
            text: announcement != null ? 'Save' : 'Post',
            onPressed: () async {
              if (bodyController.text.isEmpty) return;

              try {
                final actions = AnnouncementActions(ref, classroomId);
                if (announcement != null) {
                  await actions.update(
                    announcement.id,
                    titleController.text,
                    bodyController.text,
                  );
                } else {
                  await actions.create(
                    titleController.text.isEmpty
                        ? 'Class Update'
                        : titleController.text,
                    bodyController.text,
                  );
                }
                Navigator.pop(context);
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Failed to post: $e')));
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementList(
    BuildContext context,
    bool isTeacher,
    List<Announcement> announcements,
    WidgetRef ref,
  ) {
    if (announcements.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            'No announcements yet',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: announcements.length,
      itemBuilder: (context, index) {
        final ann = announcements[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(child: Text(ann.teacher?.name[0] ?? '?')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: Theme.of(context).textTheme.bodyMedium,
                              children: [
                                TextSpan(
                                  text: '${ann.teacher?.name ?? 'Teacher'} ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextSpan(text: ann.title),
                              ],
                            ),
                          ),
                          Text(
                            DateFormat('MMM d, yyyy').format(ann.createdAt),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (isTeacher)
                      PopupMenuButton<String>(
                        onSelected: (value) async {
                          if (value == 'edit') {
                            _showPostAnnouncementDialog(
                              context,
                              isTeacher,
                              ref,
                              announcement: ann,
                            );
                          } else if (value == 'delete') {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Delete Announcement'),
                                content: const Text(
                                  'Are you sure you want to delete this announcement?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await AnnouncementActions(
                                ref,
                                classroomId,
                              ).delete(ann.id);
                            }
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete'),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(ann.body),
              ],
            ),
          ),
        );
      },
    );
  }
}
