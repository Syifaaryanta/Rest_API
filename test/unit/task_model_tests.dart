import 'package:flutter_test/flutter_test.dart';
import 'package:latihan_supabase/models/task.dart';

void main() {
  group('Task Model Tests', () {
    group('Constructor & Basic Properties', () {
      test('should create task with required fields', () {
        final task = Task(
          title: 'Test Task',
          userId: 'user-123',
        );

        expect(task.title, 'Test Task');
        expect(task.userId, 'user-123');
        expect(task.description, '');
        expect(task.completed, false);
        expect(task.isSynced, false);
        expect(task.localId, null);
        expect(task.serverId, null);
      });

      test('should create task with all fields', () {
        final createdAt = DateTime(2025, 1, 1, 10, 0);
        final task = Task(
          localId: 1,
          serverId: 100,
          title: 'Complete Task',
          description: 'Task description',
          completed: true,
          userId: 'user-123',
          createdAt: createdAt,
          isSynced: true,
        );

        expect(task.localId, 1);
        expect(task.serverId, 100);
        expect(task.title, 'Complete Task');
        expect(task.description, 'Task description');
        expect(task.completed, true);
        expect(task.userId, 'user-123');
        expect(task.createdAt, createdAt);
        expect(task.isSynced, true);
      });
    });

    group('JSON Serialization (API)', () {
      test('should convert task to JSON for server', () {
        final task = Task(
          title: 'API Task',
          description: 'For server',
          completed: true,
          userId: 'user-123',
          createdAt: DateTime(2025, 1, 1, 10, 0),
        );

        final json = task.toJson();

        expect(json['title'], 'API Task');
        expect(json['description'], 'For server');
        expect(json['completed'], true);
        expect(json['user_id'], 'user-123');
        expect(json['created_at'], '2025-01-01T10:00:00.000');
        expect(json.containsKey('id'), false); // No serverId
      });

      test('should include serverId in JSON when present', () {
        final task = Task(
          serverId: 100,
          title: 'API Task',
          userId: 'user-123',
        );

        final json = task.toJson();

        expect(json['id'], 100);
      });

      test('should create task from JSON response', () {
        final json = {
          'id': 100,
          'title': 'Server Task',
          'description': 'From server',
          'completed': true,
          'user_id': 'user-123',
          'created_at': '2025-01-01T10:00:00.000Z',
        };

        final task = Task.fromJson(json);

        expect(task.serverId, 100);
        expect(task.title, 'Server Task');
        expect(task.description, 'From server');
        expect(task.completed, true);
        expect(task.userId, 'user-123');
        expect(task.createdAt, isNotNull);
        expect(task.isSynced, true); // Data from server is synced
      });

      test('should handle missing fields in JSON', () {
        final json = {
          'id': 100,
          'title': 'Minimal Task',
        };

        final task = Task.fromJson(json);

        expect(task.serverId, 100);
        expect(task.title, 'Minimal Task');
        expect(task.description, '');
        expect(task.completed, false);
        expect(task.userId, '');
        expect(task.createdAt, null);
      });

      test('should handle null values in JSON', () {
        final json = {
          'id': 100,
          'title': 'Task',
          'description': null,
          'completed': null,
          'user_id': null,
          'created_at': null,
        };

        final task = Task.fromJson(json);

        expect(task.serverId, 100);
        expect(task.title, 'Task');
        expect(task.description, '');
        expect(task.completed, false);
        expect(task.userId, '');
        expect(task.createdAt, null);
      });

      test('should handle invalid date format in JSON', () {
        final json = {
          'id': 100,
          'title': 'Task',
          'created_at': 'invalid-date',
        };

        final task = Task.fromJson(json);

        expect(task.createdAt, null);
      });
    });

    group('SQLite Map Conversion', () {
      test('should convert task to SQLite map', () {
        final task = Task(
          localId: 1,
          serverId: 100,
          title: 'Local Task',
          description: 'For SQLite',
          completed: true,
          userId: 'user-123',
          createdAt: DateTime(2025, 1, 1, 10, 0),
          isSynced: true,
        );

        final map = task.toMap();

        expect(map['local_id'], 1);
        expect(map['server_id'], 100);
        expect(map['title'], 'Local Task');
        expect(map['description'], 'For SQLite');
        expect(map['completed'], 1); // Boolean as integer
        expect(map['user_id'], 'user-123');
        expect(map['created_at'], '2025-01-01T10:00:00.000');
        expect(map['is_synced'], 1); // Boolean as integer
      });

      test('should convert false booleans to 0 in map', () {
        final task = Task(
          title: 'Incomplete Task',
          userId: 'user-123',
          completed: false,
          isSynced: false,
        );

        final map = task.toMap();

        expect(map['completed'], 0);
        expect(map['is_synced'], 0);
      });

      test('should create task from SQLite map', () {
        final map = {
          'local_id': 1,
          'server_id': 100,
          'title': 'SQLite Task',
          'description': 'From database',
          'completed': 1,
          'user_id': 'user-123',
          'created_at': '2025-01-01T10:00:00.000',
          'is_synced': 1,
        };

        final task = Task.fromMap(map);

        expect(task.localId, 1);
        expect(task.serverId, 100);
        expect(task.title, 'SQLite Task');
        expect(task.description, 'From database');
        expect(task.completed, true);
        expect(task.userId, 'user-123');
        expect(task.createdAt, isNotNull);
        expect(task.isSynced, true);
      });

      test('should handle 0 as false in map conversion', () {
        final map = {
          'local_id': 1,
          'title': 'Task',
          'completed': 0,
          'user_id': 'user-123',
          'is_synced': 0,
        };

        final task = Task.fromMap(map);

        expect(task.completed, false);
        expect(task.isSynced, false);
      });

      test('should handle missing fields in map', () {
        final map = {
          'title': 'Minimal Task',
        };

        final task = Task.fromMap(map);

        expect(task.localId, null);
        expect(task.serverId, null);
        expect(task.title, 'Minimal Task');
        expect(task.description, '');
        expect(task.completed, false);
        expect(task.userId, '');
        expect(task.createdAt, null);
        expect(task.isSynced, false);
      });
    });

    group('CopyWith Method', () {
      test('should copy task with modified fields', () {
        final original = Task(
          localId: 1,
          serverId: 100,
          title: 'Original',
          description: 'Original desc',
          completed: false,
          userId: 'user-123',
          isSynced: false,
        );

        final updated = original.copyWith(
          title: 'Updated',
          completed: true,
        );

        expect(updated.localId, 1);
        expect(updated.serverId, 100);
        expect(updated.title, 'Updated');
        expect(updated.description, 'Original desc');
        expect(updated.completed, true);
        expect(updated.userId, 'user-123');
        expect(updated.isSynced, false);
      });

      test('should keep original values when not specified', () {
        final original = Task(
          localId: 1,
          title: 'Original',
          userId: 'user-123',
        );

        final copied = original.copyWith();

        expect(copied.localId, original.localId);
        expect(copied.title, original.title);
        expect(copied.userId, original.userId);
      });

      test('should allow setting serverId after creation', () {
        final local = Task(
          localId: 1,
          title: 'Local Task',
          userId: 'user-123',
          isSynced: false,
        );

        final synced = local.copyWith(
          serverId: 100,
          isSynced: true,
        );

        expect(synced.localId, 1);
        expect(synced.serverId, 100);
        expect(synced.isSynced, true);
      });
    });

    group('Edge Cases', () {
      test('should handle empty strings', () {
        final task = Task(
          title: '',
          description: '',
          userId: '',
        );

        expect(task.title, '');
        expect(task.description, '');
        expect(task.userId, '');
      });

      test('should handle very long strings', () {
        final longString = 'A' * 1000;
        final task = Task(
          title: longString,
          description: longString,
          userId: 'user-123',
        );

        expect(task.title, longString);
        expect(task.description, longString);
      });

      test('should handle special characters in strings', () {
        final task = Task(
          title: 'Task with "quotes" and \'apostrophes\'',
          description: 'Special chars: !@#\$%^&*()',
          userId: 'user-123',
        );

        final json = task.toJson();
        final map = task.toMap();

        expect(json['title'], task.title);
        expect(map['title'], task.title);
      });

      test('should handle unicode characters', () {
        final task = Task(
          title: '任務 📝 Tâche',
          description: 'Unicode: 你好 مرحبا',
          userId: 'user-123',
        );

        final json = task.toJson();
        final fromJson = Task.fromJson(json);

        expect(fromJson.title, task.title);
        expect(fromJson.description, task.description);
      });
    });
  });
}
