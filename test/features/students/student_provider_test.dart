// test/features/students/student_provider_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:campus_connect/features/students/domain/entities/student.dart';
import 'package:campus_connect/features/students/domain/repositories/student_repository.dart';
import 'package:campus_connect/features/students/presentation/providers/student_provider.dart';

@GenerateMocks([StudentRepository])
import 'student_provider_test.mocks.dart';

void main() {
  late MockStudentRepository mockRepo;
  late ProviderContainer container;

  final testStudent = Student(
    id: 1,
    name: 'Juan dela Cruz',
    email: 'juan@nemsu.edu.ph',
    course: 'BSCS',
    yearLevel: 2,
    studentNumber: '2024-0001',
    createdAt: DateTime(2025, 1, 10),
  );

  setUp(() {
    mockRepo = MockStudentRepository();
    container = ProviderContainer(
      overrides: [
        studentRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('fetches students on initialization', () async {
    when(mockRepo.getStudents(page: 1, search: null))
        .thenAnswer((_) async => (students: [testStudent], total: 1, lastPage: 1));

    // Trigger notifier
    final notifier = container.read(studentListProvider.notifier);
    await notifier.fetchStudents();

    final state = container.read(studentListProvider);
    expect(state.isLoading, false);
    expect(state.students.length, 1);
    expect(state.students.first.name, 'Juan dela Cruz');
    expect(state.total, 1);
  });

  test('optimistic delete removes student and rolls back on failure', () async {
    when(mockRepo.getStudents(page: 1, search: null))
        .thenAnswer((_) async => (students: [testStudent], total: 1, lastPage: 1));

    final notifier = container.read(studentListProvider.notifier);
    await notifier.fetchStudents();

    when(mockRepo.deleteStudent(1)).thenThrow(Exception('Delete failed'));

    expect(() => notifier.deleteStudent(1), throwsA(isA<Exception>()));

    final state = container.read(studentListProvider);
    expect(state.students.length, 1);
    expect(state.students.first.id, 1);
  });
}

