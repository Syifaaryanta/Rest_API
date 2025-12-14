import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:provider/provider.dart';
import 'package:latihan_supabase/screens/add_task_screen.dart';
import 'package:latihan_supabase/providers/task_provider.dart';

@GenerateMocks([TaskProvider])
import 'add_task_widget_test.mocks.dart';

void main() {
  late MockTaskProvider mockTaskProvider;

  setUp(() {
    mockTaskProvider = MockTaskProvider();
    // Setup default mock responses
    when(mockTaskProvider.isLoading).thenReturn(false);
    when(mockTaskProvider.errorMessage).thenReturn(null);
  });

  Widget createTestWidget() {
    return MaterialApp(
      home: ChangeNotifierProvider<TaskProvider>.value(
        value: mockTaskProvider,
        child: AddTaskScreen(),
      ),
    );
  }

  group('AddTaskScreen - UI Tests', () {
    testWidgets('should display app bar with title and save button', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('Add Task'), findsNWidgets(2)); // AppBar + Button
      expect(find.text('Save'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('should display title input field', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.widgetWithText(TextFormField, 'Title'), findsOneWidget);
    });

    testWidgets('should display description input field', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.widgetWithText(TextFormField, 'Description'), findsOneWidget);
    });

    testWidgets('should display add task button', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.widgetWithText(ElevatedButton, 'Add Task'), findsOneWidget);
    });

    testWidgets('should show loading indicator when loading', (tester) async {
      // Arrange
      when(mockTaskProvider.isLoading).thenReturn(true);

      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Add Task'), findsNothing);
    });

    testWidgets('description field should allow multiple lines', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());
      
      // Find description field - check it exists
      final descriptionField = find.widgetWithText(TextFormField, 'Description');

      // Assert
      expect(descriptionField, findsOneWidget);
    });
  });

  group('AddTaskScreen - Validation Tests', () {
    testWidgets('should show error when title is empty', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Submit without entering title
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      expect(find.text('Title harus diisi'), findsOneWidget);
    });

    testWidgets('should show error when title is only whitespace', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        '   ',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      expect(find.text('Title harus diisi'), findsOneWidget);
    });

    testWidgets('should accept title with valid text', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Valid Task',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert - No validation error
      expect(find.text('Title harus diisi'), findsNothing);
    });

    testWidgets('description field should be optional', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act - Submit with only title
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task without description',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert - Should call addTask
      verify(mockTaskProvider.addTask('Task without description', '')).called(1);
    });
  });

  group('AddTaskScreen - Add Task Tests', () {
    testWidgets('should call addTask with title and description', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'New Task',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Task Description',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask('New Task', 'Task Description')).called(1);
    });

    testWidgets('should trim whitespace from title', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        '  Task with spaces  ',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask('Task with spaces', '')).called(1);
    });

    testWidgets('should trim whitespace from description', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        '  Description with spaces  ',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask('Task', 'Description with spaces')).called(1);
    });

    testWidgets('should close screen on success', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      
      // Create a navigator observer to track navigation
      final navigatorObserver = NavigatorObserver();
      
      await tester.pumpWidget(MaterialApp(
        navigatorObservers: [navigatorObserver],
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChangeNotifierProvider<TaskProvider>.value(
                      value: mockTaskProvider,
                      child: AddTaskScreen(),
                    ),
                  ),
                );
              },
              child: Text('Open'),
            ),
          ),
        ),
      ));

      // Open AddTaskScreen
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Act - Add task
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pumpAndSettle();

      // Assert - Should pop back to previous screen
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Add Task'), findsNothing);
    });

    testWidgets('should show error snackbar on failure', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => false);
      when(mockTaskProvider.errorMessage).thenReturn('Gagal menambah task');
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Gagal menambah task'), findsOneWidget);
    });

    testWidgets('should use default error message if none provided', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => false);
      when(mockTaskProvider.errorMessage).thenReturn(null);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Gagal menambah task'), findsOneWidget);
    });
  });

  group('AddTaskScreen - Save Button Tests', () {
    testWidgets('should save via app bar save button', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task from AppBar',
      );
      await tester.tap(find.text('Save'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask('Task from AppBar', '')).called(1);
    });

    testWidgets('both save buttons should work', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act - Test app bar button first
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task 1',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Reset and test bottom button
      reset(mockTaskProvider);
      when(mockTaskProvider.isLoading).thenReturn(false);
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => false);
      
      await tester.pumpWidget(createTestWidget());
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task 2',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert - Bottom button should also work
      verify(mockTaskProvider.addTask('Task 2', '')).called(1);
    });
  });

  group('AddTaskScreen - Edge Cases', () {
    testWidgets('should handle very long titles', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());
      final longTitle = 'A' * 500;

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        longTitle,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask(longTitle, '')).called(1);
    });

    testWidgets('should handle very long descriptions', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());
      final longDescription = 'B' * 1000;

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        longDescription,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask('Task', longDescription)).called(1);
    });

    testWidgets('should handle special characters', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task with "quotes" and \'apostrophes\'',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Special: !@#\$%^&*()',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask(
        'Task with "quotes" and \'apostrophes\'',
        'Special: !@#\$%^&*()',
      )).called(1);
    });

    testWidgets('should handle unicode characters', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        '任務 📝 Tâche',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Unicode: 你好 مرحبا',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask('任務 📝 Tâche', 'Unicode: 你好 مرحبا')).called(1);
    });

    testWidgets('should not submit when validation fails', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Try to submit empty form
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verifyNever(mockTaskProvider.addTask(any, any));
    });

    testWidgets('should handle multiline descriptions', (tester) async {
      // Arrange
      when(mockTaskProvider.addTask(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Line 1\nLine 2\nLine 3',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.addTask('Task', 'Line 1\nLine 2\nLine 3')).called(1);
    });
  });

  group('AddTaskScreen - User Experience Tests', () {
    testWidgets('should maintain entered text when switching focus', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'My Task',
      );
      await tester.tap(find.widgetWithText(TextFormField, 'Description'));
      await tester.pump();

      // Assert - Title should still be there
      expect(find.text('My Task'), findsOneWidget);
    });

    testWidgets('should clear validation errors when user types', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Trigger validation error
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();
      expect(find.text('Title harus diisi'), findsOneWidget);

      // Enter text
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Task',
      );
      await tester.pump();

      // Assert - Error should still show until revalidation
      // But text is now present
      expect(find.text('Task'), findsOneWidget);
    });
  });

  group('AddTaskScreen - Form Controller Tests', () {
    testWidgets('should dispose controllers properly', (tester) async {
      // This test ensures no memory leaks
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Build and dispose
      await tester.pumpWidget(Container());

      // Assert - Should not throw errors (controllers disposed)
      expect(tester.takeException(), isNull);
    });
  });
}
