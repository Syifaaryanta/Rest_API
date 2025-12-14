import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:latihan_supabase/providers/task_provider.dart';
import 'package:latihan_supabase/models/task.dart';
import 'package:mockito/annotations.dart';
import 'package:latihan_supabase/api/task_api.dart';
import 'package:latihan_supabase/local/task_local_db.dart';

// Generate mocks
@GenerateMocks([TaskApiService, TaskLocalDb])
import 'task_provider_tests.mocks.dart';

void main() {
  late TaskProvider taskProvider;
  late MockTaskApiService mockApiService;
  late MockTaskLocalDb mockLocalDb;

  setUp(() {
    mockApiService = MockTaskApiService();
    mockLocalDb = MockTaskLocalDb();
    taskProvider = TaskProvider(mockApiService, mockLocalDb);
  });

  group('TaskProvider - Auth Tests', () {
    test('initial state should be loading and unauthenticated', () {
      expect(taskProvider.isAuthenticated, false);
      expect(taskProvider.isAuthLoading, true);
      expect(taskProvider.userId, null);
      expect(taskProvider.email, null);
    });

    test('checkSession should set authenticated when session exists', () async {
      // Arrange
      when(mockApiService.loadSession()).thenAnswer((_) async => {
            'userId': 'user-123',
            'email': 'test@example.com',
            'token': 'test-token',
          });
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});

      // Act
      await taskProvider.checkSession();

      // Assert
      expect(taskProvider.isAuthenticated, true);
      expect(taskProvider.userId, 'user-123');
      expect(taskProvider.email, 'test@example.com');
      expect(taskProvider.isAuthLoading, false);
    });

    test('checkSession should remain unauthenticated when no session', () async {
      // Arrange
      when(mockApiService.loadSession()).thenAnswer((_) async => null);

      // Act
      await taskProvider.checkSession();

      // Assert
      expect(taskProvider.isAuthenticated, false);
      expect(taskProvider.userId, null);
      expect(taskProvider.isAuthLoading, false);
    });

    test('login should succeed with valid credentials', () async {
      // Arrange
      final loginResponse = {
        'user': {
          'id': 'user-123',
          'email': 'test@example.com',
        },
        'access_token': 'test-token',
      };
      when(mockApiService.login('test@example.com', 'password123'))
          .thenAnswer((_) async => loginResponse);
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});

      // Act
      final result = await taskProvider.login('test@example.com', 'password123');

      // Assert
      expect(result, true);
      expect(taskProvider.isAuthenticated, true);
      expect(taskProvider.userId, 'user-123');
      expect(taskProvider.email, 'test@example.com');
      expect(taskProvider.errorMessage, null);
    });

    test('login should fail with invalid credentials', () async {
      // Arrange
      when(mockApiService.login('test@example.com', 'wrong'))
          .thenAnswer((_) async => null);

      // Act
      final result = await taskProvider.login('test@example.com', 'wrong');

      // Assert
      expect(result, false);
      expect(taskProvider.isAuthenticated, false);
      expect(taskProvider.errorMessage, isNotNull);
    });

    test('register should succeed with valid data', () async {
      // Arrange
      final registerResponse = {
        'user': {
          'id': 'user-456',
          'email': 'new@example.com',
        },
        'access_token': 'new-token',
      };
      when(mockApiService.register('new@example.com', 'password123'))
          .thenAnswer((_) async => registerResponse);
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});

      // Act
      final result = await taskProvider.register('new@example.com', 'password123');

      // Assert
      expect(result, true);
      expect(taskProvider.isAuthenticated, true);
      expect(taskProvider.userId, 'user-456');
      expect(taskProvider.email, 'new@example.com');
    });

    test('register should fail with invalid data', () async {
      // Arrange
      when(mockApiService.register('invalid@example.com', 'weak'))
          .thenAnswer((_) async => null);

      // Act
      final result = await taskProvider.register('invalid@example.com', 'weak');

      // Assert
      expect(result, false);
      expect(taskProvider.isAuthenticated, false);
      expect(taskProvider.errorMessage, isNotNull);
    });

    test('logout should clear authentication state', () async {
      // Arrange - Login first
      final loginResponse = {
        'user': {
          'id': 'user-123',
          'email': 'test@example.com',
        },
        'access_token': 'test-token',
      };
      when(mockApiService.login(any, any)).thenAnswer((_) async => loginResponse);
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.login('test@example.com', 'password');

      // Setup logout mocks
      when(mockApiService.logout()).thenAnswer((_) async {});
      when(mockLocalDb.clearAll()).thenAnswer((_) async {});

      // Act
      await taskProvider.logout();

      // Assert
      expect(taskProvider.isAuthenticated, false);
      expect(taskProvider.userId, null);
      expect(taskProvider.email, null);
      expect(taskProvider.tasks, isEmpty);
      verify(mockApiService.logout()).called(1);
      verify(mockLocalDb.clearAll()).called(1);
    });
  });

  group('TaskProvider - Task Loading Tests', () {
    setUp(() async {
      // Setup authenticated state
      when(mockApiService.loadSession()).thenAnswer((_) async => {
            'userId': 'user-123',
            'email': 'test@example.com',
            'token': 'test-token',
          });
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.checkSession();
    });

    test('should load tasks from local database first', () async {
      // Arrange
      final localTasks = [
        Task(
          localId: 1,
          title: 'Local Task',
          userId: 'user-123',
          isSynced: false,
        ),
      ];
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => localTasks);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});

      // Act
      await taskProvider.loadTasksOfflineFirst();

      // Assert
      expect(taskProvider.tasks.length, 1);
      expect(taskProvider.tasks[0].title, 'Local Task');
      verify(mockLocalDb.getAllTasks()).called(greaterThanOrEqualTo(1));
    });

    test('should sync with server and update local database', () async {
      // Arrange
      final remoteTasks = [
        Task(
          serverId: 100,
          title: 'Server Task',
          userId: 'user-123',
          isSynced: true,
        ),
      ];
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => remoteTasks);
      when(mockApiService.getTasks()).thenAnswer((_) async => remoteTasks);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});

      // Act
      await taskProvider.loadTasksOfflineFirst();
      await Future.delayed(Duration(milliseconds: 100)); // Wait for background sync

      // Assert
      verify(mockApiService.getTasks()).called(greaterThanOrEqualTo(1));
      verify(mockLocalDb.replaceAllTasks(any)).called(greaterThanOrEqualTo(1));
    });

    test('should handle sync errors gracefully', () async {
      // Arrange
      final localTasks = [
        Task(localId: 1, title: 'Local Task', userId: 'user-123'),
      ];
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => localTasks);
      when(mockApiService.getTasks()).thenThrow(Exception('Network error'));

      // Act
      await taskProvider.loadTasksOfflineFirst();

      // Assert
      expect(taskProvider.tasks.length, 1);
      expect(taskProvider.errorMessage, contains('offline'));
    });

    test('should return 0 when no unsynced tasks', () async {
      // Arrange
      final syncedTasks = [
        Task(
          localId: 1,
          serverId: 100,
          title: 'Synced Task',
          userId: 'user-123',
          isSynced: true,
        ),
      ];
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => syncedTasks);
      when(mockApiService.getTasks()).thenAnswer((_) async => syncedTasks);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.loadTasksOfflineFirst();

      // Assert
      expect(taskProvider.unsyncedCount, 0);
    });

    test('should count unsynced tasks correctly', () async {
      // Arrange
      final mixedTasks = [
        Task(
          localId: 1,
          title: 'Unsynced 1',
          userId: 'user-123',
          isSynced: false,
        ),
        Task(
          localId: 2,
          serverId: 100,
          title: 'Synced',
          userId: 'user-123',
          isSynced: true,
        ),
        Task(
          localId: 3,
          title: 'Unsynced 2',
          userId: 'user-123',
          isSynced: false,
        ),
      ];
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => mixedTasks);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.loadTasksOfflineFirst();

      // Assert
      expect(taskProvider.unsyncedCount, 2);
    });
  });

  group('TaskProvider - Add Task Tests', () {
    setUp(() async {
      // Setup authenticated state
      when(mockApiService.loadSession()).thenAnswer((_) async => {
            'userId': 'user-123',
            'email': 'test@example.com',
          });
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.checkSession();
    });

    test('should add task locally and sync to server', () async {
      // Arrange
      when(mockLocalDb.insertTask(any)).thenAnswer((_) async => 1);
      when(mockApiService.createTask(any)).thenAnswer((_) async => Task(
            serverId: 100,
            localId: 1,
            title: 'New Task',
            description: 'Description',
            userId: 'user-123',
            isSynced: true,
          ));
      when(mockLocalDb.updateTask(any)).thenAnswer((_) async => 1);

      // Act
      final result = await taskProvider.addTask('New Task', 'Description');

      // Assert
      expect(result, true);
      expect(taskProvider.tasks.length, 1);
      expect(taskProvider.tasks[0].title, 'New Task');
      expect(taskProvider.tasks[0].isSynced, true);
      verify(mockLocalDb.insertTask(any)).called(1);
      verify(mockApiService.createTask(any)).called(1);
    });

    test('should save task locally even if server sync fails', () async {
      // Arrange
      when(mockLocalDb.insertTask(any)).thenAnswer((_) async => 1);
      when(mockApiService.createTask(any)).thenAnswer((_) async => null);

      // Act
      final result = await taskProvider.addTask('Offline Task', 'Description');

      // Assert
      expect(result, true);
      expect(taskProvider.tasks.length, 1);
      expect(taskProvider.tasks[0].isSynced, false);
      expect(taskProvider.errorMessage, contains('lokal'));
    });

    test('should handle network errors when adding task', () async {
      // Arrange
      when(mockLocalDb.insertTask(any)).thenAnswer((_) async => 1);
      when(mockApiService.createTask(any)).thenThrow(Exception('Network error'));

      // Act
      final result = await taskProvider.addTask('Task', 'Description');

      // Assert
      expect(result, true);
      expect(taskProvider.tasks.length, 1);
      expect(taskProvider.errorMessage, contains('offline'));
    });

    test('should not add task without authentication', () async {
      // Arrange - Create new provider without auth
      final unauthProvider = TaskProvider(mockApiService, mockLocalDb);

      // Act
      final result = await unauthProvider.addTask('Task', 'Description');

      // Assert
      expect(result, false);
      expect(unauthProvider.tasks.length, 0);
    });
  });

  group('TaskProvider - Toggle Task Tests', () {
    setUp(() async {
      when(mockApiService.loadSession()).thenAnswer((_) async => {
            'userId': 'user-123',
            'email': 'test@example.com',
          });
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.checkSession();
    });

    test('should toggle task completion locally and sync to server', () async {
      // Arrange
      final task = Task(
        localId: 1,
        serverId: 100,
        title: 'Task',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockLocalDb.updateTask(any)).thenAnswer((_) async => 1);
      when(mockApiService.updateTask(any)).thenAnswer((_) async => true);

      // Manually add task to provider
      taskProvider.tasks.add(task);

      // Act
      final result = await taskProvider.toggleTask(task);

      // Assert
      expect(result, true);
      expect(taskProvider.tasks[0].completed, true);
      verify(mockLocalDb.updateTask(any)).called(greaterThanOrEqualTo(1));
      verify(mockApiService.updateTask(any)).called(1);
    });

    test('should toggle task locally only when no serverId', () async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Local Task',
        userId: 'user-123',
        completed: false,
        isSynced: false,
      );
      when(mockLocalDb.updateTask(any)).thenAnswer((_) async => 1);
      taskProvider.tasks.add(task);

      // Act
      final result = await taskProvider.toggleTask(task);

      // Assert
      expect(result, true);
      expect(taskProvider.tasks[0].completed, true);
      verify(mockLocalDb.updateTask(any)).called(1);
      verifyNever(mockApiService.updateTask(any));
    });

    test('should handle server update failure', () async {
      // Arrange
      final task = Task(
        localId: 1,
        serverId: 100,
        title: 'Task',
        userId: 'user-123',
        completed: false,
      );
      when(mockLocalDb.updateTask(any)).thenAnswer((_) async => 1);
      when(mockApiService.updateTask(any)).thenAnswer((_) async => false);
      taskProvider.tasks.add(task);

      // Act
      final result = await taskProvider.toggleTask(task);

      // Assert
      expect(result, false);
      expect(taskProvider.errorMessage, isNotNull);
    });
  });

  group('TaskProvider - Delete Task Tests', () {
    setUp(() async {
      when(mockApiService.loadSession()).thenAnswer((_) async => {
            'userId': 'user-123',
            'email': 'test@example.com',
          });
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.checkSession();
    });

    test('should delete task locally and from server', () async {
      // Arrange
      final task = Task(
        localId: 1,
        serverId: 100,
        title: 'Task to delete',
        userId: 'user-123',
      );
      when(mockLocalDb.deleteTask(1)).thenAnswer((_) async => 1);
      when(mockApiService.deleteTask(100)).thenAnswer((_) async => true);
      taskProvider.tasks.add(task);

      // Act
      final result = await taskProvider.deleteTask(task);

      // Assert
      expect(result, true);
      expect(taskProvider.tasks.length, 0);
      verify(mockLocalDb.deleteTask(1)).called(1);
      verify(mockApiService.deleteTask(100)).called(1);
    });

    test('should delete local-only task without server call', () async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Local Task',
        userId: 'user-123',
      );
      when(mockLocalDb.deleteTask(1)).thenAnswer((_) async => 1);
      taskProvider.tasks.add(task);

      // Act
      final result = await taskProvider.deleteTask(task);

      // Assert
      expect(result, true);
      expect(taskProvider.tasks.length, 0);
      verify(mockLocalDb.deleteTask(1)).called(1);
      verifyNever(mockApiService.deleteTask(any));
    });

    test('should handle server delete failure', () async {
      // Arrange
      final task = Task(
        localId: 1,
        serverId: 100,
        title: 'Task',
        userId: 'user-123',
      );
      when(mockLocalDb.deleteTask(1)).thenAnswer((_) async => 1);
      when(mockApiService.deleteTask(100)).thenAnswer((_) async => false);
      taskProvider.tasks.add(task);

      // Act
      final result = await taskProvider.deleteTask(task);

      // Assert
      expect(result, false);
      expect(taskProvider.errorMessage, isNotNull);
    });

    test('should not delete task without localId', () async {
      // Arrange
      final task = Task(
        title: 'Task without ID',
        userId: 'user-123',
      );

      // Act
      final result = await taskProvider.deleteTask(task);

      // Assert
      expect(result, false);
      verifyNever(mockLocalDb.deleteTask(any));
    });
  });

  group('TaskProvider - Error Handling', () {
    test('should clear error message', () async {
      // Arrange
      when(mockApiService.loadSession()).thenAnswer((_) async => {
            'userId': 'user-123',
            'email': 'test@example.com',
          });
      when(mockLocalDb.getAllTasks()).thenAnswer((_) async => []);
      when(mockApiService.getTasks()).thenAnswer((_) async => []);
      when(mockLocalDb.replaceAllTasks(any)).thenAnswer((_) async {});
      await taskProvider.checkSession();
      when(mockApiService.login(any, any)).thenAnswer((_) async => null);
      await taskProvider.login('test@test.com', 'wrong');

      // Act
      taskProvider.clearError();

      // Assert
      expect(taskProvider.errorMessage, null);
    });
  });
}
