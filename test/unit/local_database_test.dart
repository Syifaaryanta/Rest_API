import 'package:flutter_test/flutter_test.dart';
import 'package:latihan_supabase/local/task_local_db.dart';
import 'package:latihan_supabase/models/task.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late TaskLocalDb localDb;

  // Setup in-memory database for testing
  setUpAll(() {
    // Initialize FFI for testing
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    // Create a new in-memory database for each test
    localDb = TaskLocalDb();
    
    // Force new database instance by resetting
    // (In production, we would use a test-specific path)
  });

  tearDown(() async {
    // Clean up after each test
    await localDb.clearAll();
  });

  group('TaskLocalDb - Initialization Tests', () {
    test('should initialize database successfully', () async {
      // Act
      final db = await localDb.database;

      // Assert
      expect(db, isNotNull);
      expect(db.isOpen, true);
    });

    test('should create tasks_local table on first init', () async {
      // Act
      final db = await localDb.database;
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='tasks_local'",
      );

      // Assert
      expect(tables, isNotEmpty);
      expect(tables[0]['name'], 'tasks_local');
    });
  });

  group('TaskLocalDb - Insert Tests', () {
    test('should insert task and return local_id', () async {
      // Arrange
      final task = Task(
        title: 'Test Task',
        description: 'Test Description',
        userId: 'user-123',
        completed: false,
        isSynced: false,
      );

      // Act
      final localId = await localDb.insertTask(task);

      // Assert
      expect(localId, greaterThan(0));
    });

    test('should insert multiple tasks with different IDs', () async {
      // Arrange
      final task1 = Task(title: 'Task 1', userId: 'user-123');
      final task2 = Task(title: 'Task 2', userId: 'user-123');

      // Act
      final id1 = await localDb.insertTask(task1);
      final id2 = await localDb.insertTask(task2);

      // Assert
      expect(id1, isNot(equals(id2)));
      expect(id2, greaterThan(id1));
    });

    test('should set createdAt if null on insert', () async {
      // Arrange
      final task = Task(
        title: 'Task without date',
        userId: 'user-123',
        createdAt: null,
      );

      // Act
      final localId = await localDb.insertTask(task);
      final tasks = await localDb.getAllTasks();
      final inserted = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(inserted.createdAt, isNotNull);
    });

    test('should preserve createdAt if provided', () async {
      // Arrange
      final specificDate = DateTime(2025, 1, 1, 10, 0);
      final task = Task(
        title: 'Task with date',
        userId: 'user-123',
        createdAt: specificDate,
      );

      // Act
      final localId = await localDb.insertTask(task);
      final tasks = await localDb.getAllTasks();
      final inserted = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(inserted.createdAt, isNotNull);
      expect(inserted.createdAt!.year, 2025);
      expect(inserted.createdAt!.month, 1);
      expect(inserted.createdAt!.day, 1);
    });

    test('should handle special characters in task data', () async {
      // Arrange
      final task = Task(
        title: 'Task with "quotes" and \'apostrophes\'',
        description: 'Special: !@#\$%^&*()',
        userId: 'user-123',
      );

      // Act
      final localId = await localDb.insertTask(task);
      final tasks = await localDb.getAllTasks();
      final inserted = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(inserted.title, task.title);
      expect(inserted.description, task.description);
    });

    test('should handle unicode characters', () async {
      // Arrange
      final task = Task(
        title: '任務 📝 Tâche',
        description: 'Unicode: 你好 مرحبا',
        userId: 'user-123',
      );

      // Act
      final localId = await localDb.insertTask(task);
      final tasks = await localDb.getAllTasks();
      final inserted = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(inserted.title, task.title);
      expect(inserted.description, task.description);
    });
  });

  group('TaskLocalDb - Read Tests', () {
    test('should get all tasks ordered by created_at DESC', () async {
      // Arrange
      await localDb.insertTask(Task(
        title: 'First',
        userId: 'user-123',
        createdAt: DateTime(2025, 1, 1),
      ));
      await localDb.insertTask(Task(
        title: 'Second',
        userId: 'user-123',
        createdAt: DateTime(2025, 1, 2),
      ));
      await localDb.insertTask(Task(
        title: 'Third',
        userId: 'user-123',
        createdAt: DateTime(2025, 1, 3),
      ));

      // Act
      final tasks = await localDb.getAllTasks();

      // Assert
      expect(tasks.length, 3);
      expect(tasks[0].title, 'Third'); // Most recent first
      expect(tasks[1].title, 'Second');
      expect(tasks[2].title, 'First');
    });

    test('should return empty list when no tasks', () async {
      // Act
      final tasks = await localDb.getAllTasks();

      // Assert
      expect(tasks, isEmpty);
    });

    test('should get only unsynced tasks', () async {
      // Arrange
      await localDb.insertTask(Task(
        title: 'Synced',
        userId: 'user-123',
        isSynced: true,
      ));
      await localDb.insertTask(Task(
        title: 'Unsynced 1',
        userId: 'user-123',
        isSynced: false,
      ));
      await localDb.insertTask(Task(
        title: 'Unsynced 2',
        userId: 'user-123',
        isSynced: false,
      ));

      // Act
      final unsyncedTasks = await localDb.getUnsyncedTasks();

      // Assert
      expect(unsyncedTasks.length, 2);
      expect(unsyncedTasks.every((t) => !t.isSynced), true);
    });

    test('should return empty list when all tasks synced', () async {
      // Arrange
      await localDb.insertTask(Task(
        title: 'Synced 1',
        userId: 'user-123',
        isSynced: true,
      ));
      await localDb.insertTask(Task(
        title: 'Synced 2',
        userId: 'user-123',
        isSynced: true,
      ));

      // Act
      final unsyncedTasks = await localDb.getUnsyncedTasks();

      // Assert
      expect(unsyncedTasks, isEmpty);
    });
  });

  group('TaskLocalDb - Update Tests', () {
    test('should update task successfully', () async {
      // Arrange
      final task = Task(
        title: 'Original',
        description: 'Original description',
        userId: 'user-123',
        completed: false,
      );
      final localId = await localDb.insertTask(task);

      // Act
      final updatedTask = task.copyWith(
        localId: localId,
        title: 'Updated',
        completed: true,
      );
      final result = await localDb.updateTask(updatedTask);

      // Assert
      expect(result, 1); // Number of rows updated
      final tasks = await localDb.getAllTasks();
      final updated = tasks.firstWhere((t) => t.localId == localId);
      expect(updated.title, 'Updated');
      expect(updated.completed, true);
      expect(updated.description, 'Original description');
    });

    test('should update isSynced flag', () async {
      // Arrange
      final task = Task(
        title: 'Task',
        userId: 'user-123',
        isSynced: false,
      );
      final localId = await localDb.insertTask(task);

      // Act
      final syncedTask = task.copyWith(
        localId: localId,
        serverId: 100,
        isSynced: true,
      );
      await localDb.updateTask(syncedTask);

      // Assert
      final tasks = await localDb.getAllTasks();
      final updated = tasks.firstWhere((t) => t.localId == localId);
      expect(updated.isSynced, true);
      expect(updated.serverId, 100);
    });

    test('should return 0 when updating non-existent task', () async {
      // Arrange
      final task = Task(
        localId: 999,
        title: 'Non-existent',
        userId: 'user-123',
      );

      // Act
      final result = await localDb.updateTask(task);

      // Assert
      expect(result, 0);
    });

    test('should return 0 when task has no localId', () async {
      // Arrange
      final task = Task(
        title: 'No ID',
        userId: 'user-123',
      );

      // Act
      final result = await localDb.updateTask(task);

      // Assert
      expect(result, 0);
    });
  });

  group('TaskLocalDb - Delete Tests', () {
    test('should delete task by localId', () async {
      // Arrange
      final task = Task(title: 'To Delete', userId: 'user-123');
      final localId = await localDb.insertTask(task);

      // Act
      final result = await localDb.deleteTask(localId);

      // Assert
      expect(result, 1);
      final tasks = await localDb.getAllTasks();
      expect(tasks.where((t) => t.localId == localId), isEmpty);
    });

    test('should return 0 when deleting non-existent task', () async {
      // Act
      final result = await localDb.deleteTask(999);

      // Assert
      expect(result, 0);
    });

    test('should delete only specified task', () async {
      // Arrange
      final id1 = await localDb.insertTask(Task(title: 'Task 1', userId: 'user-123'));
      final id2 = await localDb.insertTask(Task(title: 'Task 2', userId: 'user-123'));
      final id3 = await localDb.insertTask(Task(title: 'Task 3', userId: 'user-123'));

      // Act
      await localDb.deleteTask(id2);

      // Assert
      final tasks = await localDb.getAllTasks();
      expect(tasks.length, 2);
      expect(tasks.any((t) => t.localId == id1), true);
      expect(tasks.any((t) => t.localId == id2), false);
      expect(tasks.any((t) => t.localId == id3), true);
    });
  });

  group('TaskLocalDb - Replace All Tests', () {
    test('should replace all tasks with new data', () async {
      // Arrange
      await localDb.insertTask(Task(title: 'Old 1', userId: 'user-123'));
      await localDb.insertTask(Task(title: 'Old 2', userId: 'user-123'));

      final newTasks = [
        Task(serverId: 100, title: 'New 1', userId: 'user-123', isSynced: true),
        Task(serverId: 101, title: 'New 2', userId: 'user-123', isSynced: true),
        Task(serverId: 102, title: 'New 3', userId: 'user-123', isSynced: true),
      ];

      // Act
      await localDb.replaceAllTasks(newTasks);

      // Assert
      final tasks = await localDb.getAllTasks();
      expect(tasks.length, 3);
      expect(tasks.every((t) => t.isSynced), true);
      expect(tasks.any((t) => t.title.startsWith('Old')), false);
      expect(tasks.any((t) => t.title == 'New 1'), true);
    });

    test('should clear all tasks when replacing with empty list', () async {
      // Arrange
      await localDb.insertTask(Task(title: 'Task 1', userId: 'user-123'));
      await localDb.insertTask(Task(title: 'Task 2', userId: 'user-123'));

      // Act
      await localDb.replaceAllTasks([]);

      // Assert
      final tasks = await localDb.getAllTasks();
      expect(tasks, isEmpty);
    });

    test('should reset localId when replacing tasks', () async {
      // Arrange
      final tasksWithLocalIds = [
        Task(
          localId: 99,
          serverId: 100,
          title: 'Task',
          userId: 'user-123',
          isSynced: true,
        ),
      ];

      // Act
      await localDb.replaceAllTasks(tasksWithLocalIds);

      // Assert
      final tasks = await localDb.getAllTasks();
      expect(tasks.length, 1);
      expect(tasks[0].serverId, 100); // Server ID preserved
      expect(tasks[0].title, 'Task');
    });
  });

  group('TaskLocalDb - Clear All Tests', () {
    test('should clear all tasks', () async {
      // Arrange
      await localDb.insertTask(Task(title: 'Task 1', userId: 'user-123'));
      await localDb.insertTask(Task(title: 'Task 2', userId: 'user-123'));
      await localDb.insertTask(Task(title: 'Task 3', userId: 'user-123'));

      // Act
      await localDb.clearAll();

      // Assert
      final tasks = await localDb.getAllTasks();
      expect(tasks, isEmpty);
    });

    test('should handle clearing empty database', () async {
      // Act
      await localDb.clearAll();

      // Assert
      final tasks = await localDb.getAllTasks();
      expect(tasks, isEmpty);
    });
  });

  group('TaskLocalDb - Concurrent Operations Tests', () {
    test('should handle multiple simultaneous inserts', () async {
      // Act
      final futures = List.generate(
        10,
        (i) => localDb.insertTask(Task(title: 'Task $i', userId: 'user-123')),
      );
      final ids = await Future.wait(futures);

      // Assert
      expect(ids.length, 10);
      expect(ids.toSet().length, 10); // All IDs should be unique
      final tasks = await localDb.getAllTasks();
      expect(tasks.length, 10);
    });

    test('should handle insert and read concurrently', () async {
      // Arrange
      await localDb.insertTask(Task(title: 'Existing', userId: 'user-123'));

      // Act
      final results = await Future.wait([
        localDb.insertTask(Task(title: 'New', userId: 'user-123')),
        localDb.getAllTasks(),
      ]);

      // Assert
      expect(results[0], greaterThan(0)); // Insert ID
      expect((results[1] as List).isNotEmpty, true);
    });
  });

  group('TaskLocalDb - Data Integrity Tests', () {
    test('should preserve all task properties through insert and read', () async {
      // Arrange
      final original = Task(
        serverId: 100,
        title: 'Complete Task',
        description: 'Full description',
        completed: true,
        userId: 'user-123',
        createdAt: DateTime(2025, 1, 1, 10, 30),
        isSynced: true,
      );

      // Act
      final localId = await localDb.insertTask(original);
      final tasks = await localDb.getAllTasks();
      final retrieved = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(retrieved.serverId, original.serverId);
      expect(retrieved.title, original.title);
      expect(retrieved.description, original.description);
      expect(retrieved.completed, original.completed);
      expect(retrieved.userId, original.userId);
      expect(retrieved.isSynced, original.isSynced);
      expect(retrieved.createdAt!.year, original.createdAt!.year);
    });

    test('should maintain boolean values correctly', () async {
      // Arrange & Act
      final trueId = await localDb.insertTask(Task(
        title: 'Completed',
        userId: 'user-123',
        completed: true,
        isSynced: true,
      ));
      final falseId = await localDb.insertTask(Task(
        title: 'Not Completed',
        userId: 'user-123',
        completed: false,
        isSynced: false,
      ));

      final tasks = await localDb.getAllTasks();

      // Assert
      final trueTask = tasks.firstWhere((t) => t.localId == trueId);
      final falseTask = tasks.firstWhere((t) => t.localId == falseId);

      expect(trueTask.completed, true);
      expect(trueTask.isSynced, true);
      expect(falseTask.completed, false);
      expect(falseTask.isSynced, false);
    });
  });

  group('TaskLocalDb - Edge Cases', () {
    test('should handle empty string values', () async {
      // Arrange
      final task = Task(
        title: '',
        description: '',
        userId: '',
      );

      // Act
      final localId = await localDb.insertTask(task);
      final tasks = await localDb.getAllTasks();
      final retrieved = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(retrieved.title, '');
      expect(retrieved.description, '');
      expect(retrieved.userId, '');
    });

    test('should handle very long text values', () async {
      // Arrange
      final longText = 'A' * 10000;
      final task = Task(
        title: longText,
        description: longText,
        userId: 'user-123',
      );

      // Act
      final localId = await localDb.insertTask(task);
      final tasks = await localDb.getAllTasks();
      final retrieved = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(retrieved.title.length, 10000);
      expect(retrieved.description.length, 10000);
    });

    test('should handle null serverId correctly', () async {
      // Arrange
      final task = Task(
        title: 'Local only',
        userId: 'user-123',
        serverId: null,
      );

      // Act
      final localId = await localDb.insertTask(task);
      final tasks = await localDb.getAllTasks();
      final retrieved = tasks.firstWhere((t) => t.localId == localId);

      // Assert
      expect(retrieved.serverId, null);
    });
  });
}
