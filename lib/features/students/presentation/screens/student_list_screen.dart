// lib/features/students/presentation/screens/student_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/student_provider.dart';
import '../../domain/entities/student.dart';
import '../../../../shared/widgets/loading_shimmer.dart';
import '../../../../shared/widgets/empty_state.dart';

class StudentListScreen extends ConsumerStatefulWidget {
  const StudentListScreen({super.key});

  @override
  ConsumerState<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends ConsumerState<StudentListScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(studentListProvider.notifier).loadMore();
    }
  }

  void _onSearch(String value) {
    ref.read(studentSearchProvider.notifier).state = value;
    ref.read(studentListProvider.notifier).fetchStudents(search: value);
  }

  Future<void> _confirmDelete(BuildContext ctx, Student student) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text('Remove ${student.name}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && ctx.mounted) {
      try {
        await ref.read(studentListProvider.notifier).deleteStudent(student.id);
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text('${student.name} deleted.')),
          );
        }
      } catch (_) {
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete student.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentListProvider);
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.valueOrNull;
    final role = (user?['role'] as String? ?? '').toLowerCase().trim();
    final userEmail = (user?['email'] as String? ?? '').toLowerCase().trim();
    final userStudentId = (user?['student_id'] as String? ?? '').trim();
    final isAdminOrFaculty = role == 'admin' || role == 'faculty';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SearchBar(
              controller: _searchCtrl,
              hintText: 'Search by name, email, course...',
              onChanged: _onSearch,
              trailing: [
                if (_searchCtrl.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      _onSearch('');
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(studentListProvider.notifier)
            .fetchStudents(search: _searchCtrl.text),
        child: Builder(
          builder: (context) {
            if (state.isLoading || userAsync.isLoading) return const LoadingShimmer();

            if (state.error != null && state.students.isEmpty) {
              return EmptyState(
                icon: Icons.cloud_off,
                title: 'Could not load students',
                subtitle: state.error!,
                action: TextButton(
                  onPressed: () => ref
                      .read(studentListProvider.notifier)
                      .fetchStudents(),
                  child: const Text('Retry'),
                ),
              );
            }

            if (state.students.isEmpty) {
              return const EmptyState(
                icon: Icons.school_outlined,
                title: 'No students yet',
                subtitle: 'Tap + to add the first student.',
              );
            }

            return Column(
              children: [
                // Total count banner with active role badge
                Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${state.total} student${state.total == 1 ? "" : "s"}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      if (role.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isAdminOrFaculty
                                ? Colors.blue.withAlpha(40)
                                : Colors.grey.withAlpha(40),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isAdminOrFaculty ? Colors.blue : Colors.grey,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Role: ${role.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isAdminOrFaculty ? Colors.blue.shade800 : Colors.black54,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: _scrollCtrl,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: state.students.length + (state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      if (i == state.students.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      final s = state.students[i];
                      final isOwnRecord = s.email.toLowerCase().trim() == userEmail ||
                          (userStudentId.isNotEmpty && s.studentNumber?.trim() == userStudentId);
                      final canEdit = isAdminOrFaculty || isOwnRecord;
                      final canDelete = isAdminOrFaculty;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              Theme.of(ctx).colorScheme.primaryContainer,
                          child: Text(
                            s.name[0].toUpperCase(),
                            style: TextStyle(
                              color: Theme.of(ctx).colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          s.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('${s.course} · Year ${s.yearLevel}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (canEdit)
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => context.push('/students/${s.id}/edit'),
                              ),
                            if (canDelete)
                              IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _confirmDelete(ctx, s),
                              ),
                          ],
                        ),
                        onTap: () => context.push('/students/${s.id}'),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: isAdminOrFaculty
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/students/create'),
              icon: const Icon(Icons.add),
              label: const Text('Add Student'),
            )
          : null,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }
}

