// test/helpers/test_helpers.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:latihan_supabase/models/task.dart';

/// Test fixtures - Sample data for testing
class TestFixtures {
  static const String validEmail = 'test@example.com';
  static const String validPassword = 'password123';
  static const String testUserId = 'test-user-id-123';
  static const String testToken = 'test-jwt-token-12345';

  static Task createTestTask({
    int? localId,
    int? serverId,
    String title = 'Test Task',
    String description = 'Test Description',
    bool completed = false,
    String userId = testUserId,
    DateTime? createdAt,
    bool isSynced = false,
  }) {
    return Task(
      localId: localId,
      serverId: serverId,
      title: title,
      description: description,
      completed: completed,
      userId: userId,
      createdAt: createdAt ?? DateTime.now(),
      isSynced: isSynced,
    );
  }

  static List<Task> createTestTaskList({int count = 3}) {
    return List.generate(
      count,
      (index) => createTestTask(
        localId: index + 1,
        serverId: (index + 1) * 10,
        title: 'Task ${index + 1}',
        description: 'Description ${index + 1}',
        completed: index % 2 == 0,
        isSynced: true,
      ),
    );
  }

  static Map<String, dynamic> createUserJson({String? email, String? userId}) {
    return {'email': email ?? validEmail, 'id': userId ?? testUserId};
  }

  static Map<String, dynamic> createTaskJson({
    int? id,
    String? title,
    String? description,
    bool? completed,
    String? userId,
    String? createdAt,
  }) {
    return {
      'id': id ?? 1,
      'title': title ?? 'Test Task',
      'description': description ?? 'Test Description',
      'completed': completed ?? false,
      'user_id': userId ?? testUserId,
      'created_at': createdAt ?? DateTime.now().toIso8601String(),
    };
  }
}

/// Helper untuk setup SharedPreferences di test
class SharedPreferencesHelper {
  static Future<void> setupMockSharedPreferences({
    String? token,
    String? email,
    String? userId,
  }) async {
    final values = <String, Object>{};

    if (token != null) {
      values['auth_token'] = token;
    }
    if (email != null) {
      values['user_email'] = email;
    }
    if (userId != null) {
      values['user_id'] = userId;
    }

    SharedPreferences.setMockInitialValues(values);
  }

  static Future<void> clearMockSharedPreferences() async {
    SharedPreferences.setMockInitialValues({});
  }
}

/// Helper untuk verify async operations di test
class AsyncTestHelper {
  /// Tunggu sampai condition terpenuhi atau timeout
  static Future<void> waitUntil(
    bool Function() condition, {
    Duration timeout = const Duration(seconds: 5),
    Duration interval = const Duration(milliseconds: 100),
  }) async {
    final endTime = DateTime.now().add(timeout);

    while (!condition()) {
      if (DateTime.now().isAfter(endTime)) {
        throw TimeoutException('Condition not met within timeout');
      }
      await Future.delayed(interval);
    }
  }
}

/// Custom matchers untuk testing
Matcher isTask({
  int? localId,
  int? serverId,
  String? title,
  String? description,
  bool? completed,
  String? userId,
  bool? isSynced,
}) {
  return _TaskMatcher(
    localId: localId,
    serverId: serverId,
    title: title,
    description: description,
    completed: completed,
    userId: userId,
    isSynced: isSynced,
  );
}

class _TaskMatcher extends Matcher {
  final int? localId;
  final int? serverId;
  final String? title;
  final String? description;
  final bool? completed;
  final String? userId;
  final bool? isSynced;

  _TaskMatcher({
    this.localId,
    this.serverId,
    this.title,
    this.description,
    this.completed,
    this.userId,
    this.isSynced,
  });

  @override
  bool matches(dynamic item, Map matchState) {
    if (item is! Task) return false;

    if (localId != null && item.localId != localId) return false;
    if (serverId != null && item.serverId != serverId) return false;
    if (title != null && item.title != title) return false;
    if (description != null && item.description != description) return false;
    if (completed != null && item.completed != completed) return false;
    if (userId != null && item.userId != userId) return false;
    if (isSynced != null && item.isSynced != isSynced) return false;

    return true;
  }

  @override
  Description describe(Description description) {
    return description.add('Task matching specified criteria');
  }
}

class TimeoutException implements Exception {
  final String message;
  TimeoutException(this.message);

  @override
  String toString() => message;
}
