import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:provider/provider.dart';
import 'package:latihan_supabase/screens/task_list_screen.dart';
import 'package:latihan_supabase/providers/task_provider.dart';
import 'package:latihan_supabase/models/task.dart';

@GenerateMocks([TaskProvider])
import 'task_list_widget_test.mocks.dart';

void main() {
  late MockTaskProvider mockTaskProvider;

  setUp(() {
    mockTaskProvider = MockTaskProvider();
    // Setup default mock responses
    when(mockTaskProvider.tasks).thenReturn([]);
    when(mockTaskProvider.isTaskLoading).thenReturn(false);
    when(mockTaskProvider.isSyncing).thenReturn(false);
    when(mockTaskProvider.unsyncedCount).thenReturn(0);
    when(mockTaskProvider.errorMessage).thenReturn(null);
    when(mockTaskProvider.loadTasksOfflineFirst()).thenAnswer((_) async {});
    when(mockTaskProvider.logout()).thenAnswer((_) async {});
  });

  Widget createTestWidget() {
    return MaterialApp(
      home: ChangeNotifierProvider<TaskProvider>.value(
        value: mockTaskProvider,
        child: TaskListScreen(),
      ),
    );
  }

  group('TaskListScreen - UI Tests', () {
    testWidgets('should display app bar with title', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('My Tasks (0)'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('should display sync status icon', (tester) async {
      // Arrange
      when(mockTaskProvider.unsyncedCount).thenReturn(0);
      when(mockTaskProvider.isSyncing).thenReturn(false);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert - Should show cloud_done when synced
      expect(find.byIcon(Icons.cloud_done), findsOneWidget);
    });

    testWidgets('should display refresh button', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets('should display floating action button', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('should show empty state when no tasks', (tester) async {
      // Arrange
      when(mockTaskProvider.tasks).thenReturn([]);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('Belum ada tasks'), findsOneWidget);
      expect(find.text('Tap + untuk menambah task pertama'), findsOneWidget);
      expect(find.byIcon(Icons.task_alt), findsOneWidget);
    });

    testWidgets('should show loading indicator when loading', (tester) async {
      // Arrange
      when(mockTaskProvider.isTaskLoading).thenReturn(true);
      when(mockTaskProvider.tasks).thenReturn([]);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('TaskListScreen - Task List Tests', () {
    testWidgets('should display list of tasks', (tester) async {
      // Arrange
      final tasks = [
        Task(
          localId: 1,
          title: 'Task 1',
          description: 'Description 1',
          userId: 'user-123',
          completed: false,
          isSynced: true,
        ),
        Task(
          localId: 2,
          title: 'Task 2',
          description: 'Description 2',
          userId: 'user-123',
          completed: true,
          isSynced: true,
        ),
      ];
      when(mockTaskProvider.tasks).thenReturn(tasks);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('Task 1'), findsOneWidget);
      expect(find.text('Task 2'), findsOneWidget);
      expect(find.text('Description 1'), findsOneWidget);
      expect(find.text('Description 2'), findsOneWidget);
      expect(find.text('My Tasks (2)'), findsOneWidget);
    });

    testWidgets('should display checkboxes for tasks', (tester) async {
      // Arrange
      final tasks = [
        Task(
          localId: 1,
          title: 'Task 1',
          userId: 'user-123',
          completed: false,
          isSynced: true,
        ),
      ];
      when(mockTaskProvider.tasks).thenReturn(tasks);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byType(Checkbox), findsOneWidget);
    });

    testWidgets('should show strikethrough for completed tasks', (tester) async {
      // Arrange
      final tasks = [
        Task(
          localId: 1,
          title: 'Completed Task',
          userId: 'user-123',
          completed: true,
          isSynced: true,
        ),
      ];
      when(mockTaskProvider.tasks).thenReturn(tasks);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      final textWidget = tester.widget<Text>(find.text('Completed Task'));
      expect(textWidget.style?.decoration, TextDecoration.lineThrough);
    });

    testWidgets('should show check icon for completed tasks', (tester) async {
      // Arrange
      final tasks = [
        Task(
          localId: 1,
          title: 'Completed Task',
          userId: 'user-123',
          completed: true,
          isSynced: true,
        ),
      ];
      when(mockTaskProvider.tasks).thenReturn(tasks);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });

    testWidgets('should show offline indicator for unsynced tasks', (tester) async {
      // Arrange
      final tasks = [
        Task(
          localId: 1,
          title: 'Unsynced Task',
          userId: 'user-123',
          completed: false,
          isSynced: false,
        ),
      ];
      when(mockTaskProvider.tasks).thenReturn(tasks);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byIcon(Icons.offline_bolt), findsOneWidget);
      expect(find.text('Belum terkirim ke server'), findsOneWidget);
    });
  });

  group('TaskListScreen - Sync Status Tests', () {
    testWidgets('should show syncing status', (tester) async {
      // Arrange
      when(mockTaskProvider.isSyncing).thenReturn(true);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('Sinkronisasi dengan server...'), findsOneWidget);
      expect(find.byIcon(Icons.sync), findsOneWidget);
    });

    testWidgets('should show unsynced count', (tester) async {
      // Arrange
      when(mockTaskProvider.unsyncedCount).thenReturn(3);
      when(mockTaskProvider.isSyncing).thenReturn(false);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('3 task belum tersinkron'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    });

    testWidgets('should show all synced status', (tester) async {
      // Arrange
      when(mockTaskProvider.unsyncedCount).thenReturn(0);
      when(mockTaskProvider.isSyncing).thenReturn(false);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('Semua data tersinkron'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done), findsOneWidget);
    });
  });

  group('TaskListScreen - Interaction Tests', () {
    testWidgets('should call loadTasksOfflineFirst on refresh', (tester) async {
      // Arrange
      final tasks = [
        Task(localId: 1, title: 'Task', userId: 'user-123'),
      ];
      when(mockTaskProvider.tasks).thenReturn(tasks);

      // Act
      await tester.pumpWidget(createTestWidget());
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.loadTasksOfflineFirst()).called(greaterThanOrEqualTo(1));
    });

    testWidgets('should call toggleTask when checkbox tapped', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Task',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);
      when(mockTaskProvider.toggleTask(any)).thenAnswer((_) async => true);

      // Act
      await tester.pumpWidget(createTestWidget());
      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.toggleTask(any)).called(1);
    });

    testWidgets('should show error snackbar when toggle fails', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Task',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);
      when(mockTaskProvider.toggleTask(any)).thenAnswer((_) async => false);

      // Act
      await tester.pumpWidget(createTestWidget());
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Gagal update task'), findsOneWidget);
    });

    testWidgets('should show delete dialog when delete tapped', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Task to delete',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);

      // Act
      await tester.pumpWidget(createTestWidget());
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Hapus Task'), findsOneWidget);
      expect(find.text('Yakin ingin menghapus task ini?'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
    });

    testWidgets('should call deleteTask when confirmed', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Task to delete',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);
      when(mockTaskProvider.deleteTask(any)).thenAnswer((_) async => true);

      // Act
      await tester.pumpWidget(createTestWidget());
      
      // Open menu
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      
      // Tap delete
      await tester.tap(find.text('Hapus').first);
      await tester.pumpAndSettle();
      
      // Confirm dialog
      await tester.tap(find.text('Hapus').last);
      await tester.pumpAndSettle();

      // Assert
      verify(mockTaskProvider.deleteTask(any)).called(1);
      expect(find.text('Task dihapus'), findsOneWidget);
    });

    testWidgets('should not delete when cancelled', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Task',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);

      // Act
      await tester.pumpWidget(createTestWidget());
      
      // Open menu
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      
      // Tap delete
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      
      // Cancel dialog
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Assert
      verifyNever(mockTaskProvider.deleteTask(any));
    });

    testWidgets('should show error when delete fails', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Task',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);
      when(mockTaskProvider.deleteTask(any)).thenAnswer((_) async => false);

      // Act
      await tester.pumpWidget(createTestWidget());
      
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus').last);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Gagal menghapus task'), findsOneWidget);
    });

    testWidgets('should call logout when menu item tapped', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());
      
      // Open menu - find the icon button in app bar
      final popupMenuButtons = find.byType(PopupMenuButton);
      final appBarMenu = popupMenuButtons.last; // Last one should be in AppBar
      await tester.tap(appBarMenu);
      await tester.pumpAndSettle();
      
      // Tap logout
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      // Assert
      verify(mockTaskProvider.logout()).called(1);
    });
  });

  group('TaskListScreen - Error Handling Tests', () {
    testWidgets('should show error state with retry button', (tester) async {
      // Arrange
      when(mockTaskProvider.errorMessage).thenReturn('Network error');
      when(mockTaskProvider.tasks).thenReturn([]);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Network error'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets('should retry loading when retry button tapped', (tester) async {
      // Arrange
      when(mockTaskProvider.errorMessage).thenReturn('Network error');
      when(mockTaskProvider.tasks).thenReturn([]);

      // Act
      await tester.pumpWidget(createTestWidget());
      await tester.tap(find.text('Coba Lagi'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.loadTasksOfflineFirst()).called(greaterThanOrEqualTo(1));
    });

    testWidgets('should show error message but still display tasks', (tester) async {
      // Arrange
      when(mockTaskProvider.errorMessage).thenReturn('Sync failed');
      when(mockTaskProvider.tasks).thenReturn([
        Task(localId: 1, title: 'Cached Task', userId: 'user-123'),
      ]);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert - Should show tasks, not error state
      expect(find.text('Cached Task'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });
  });

  group('TaskListScreen - Pull to Refresh Tests', () {
    testWidgets('should refresh tasks on pull down', (tester) async {
      // Arrange
      final tasks = [
        Task(localId: 1, title: 'Task', userId: 'user-123'),
      ];
      when(mockTaskProvider.tasks).thenReturn(tasks);

      // Act
      await tester.pumpWidget(createTestWidget());
      
      // Drag down to trigger refresh
      await tester.drag(find.byType(RefreshIndicator), const Offset(0, 300));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.loadTasksOfflineFirst()).called(greaterThanOrEqualTo(1));
    });
  });

  group('TaskListScreen - Edge Cases', () {
    testWidgets('should handle long task titles', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'A' * 200,
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert - Should not crash and display text
      expect(find.text('A' * 200), findsOneWidget);
    });

    testWidgets('should handle tasks with empty descriptions', (tester) async {
      // Arrange
      final task = Task(
        localId: 1,
        title: 'Task',
        description: '',
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert - Description should not be displayed
      expect(find.text('Task'), findsOneWidget);
    });

    testWidgets('should truncate long descriptions', (tester) async {
      // Arrange
      final longDescription = 'Description ' * 50;
      final task = Task(
        localId: 1,
        title: 'Task',
        description: longDescription,
        userId: 'user-123',
        completed: false,
        isSynced: true,
      );
      when(mockTaskProvider.tasks).thenReturn([task]);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert - Should display with ellipsis (maxLines: 2)
      final textWidget = tester.widget<Text>(find.text(longDescription));
      expect(textWidget.maxLines, 2);
      expect(textWidget.overflow, TextOverflow.ellipsis);
    });
  });
}
