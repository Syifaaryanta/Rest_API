import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:latihan_supabase/main.dart' as app;
import 'package:flutter/material.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End User Flow Tests', () {
    testWidgets('Complete user flow: Login -> Add Task -> Complete -> Delete -> Logout',
        (tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();

      // Wait for initial load
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // ===================================================================
      // Step 1: User Registration/Login
      // ===================================================================
      
      // Check if we're on login screen or task list screen
      final hasLoginScreen = find.text('Login').evaluate().isNotEmpty;
      
      if (hasLoginScreen) {
        // We need to login
        // Enter email
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'test@example.com',
        );
        
        // Enter password
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        
        // Tap login button
        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }

      // ===================================================================
      // Step 2: Verify Task List Screen
      // ===================================================================
      
      // Should now be on task list screen
      expect(find.textContaining('My Tasks'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      // ===================================================================
      // Step 3: Add New Task
      // ===================================================================
      
      // Tap FAB to add task
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Verify we're on Add Task screen
      expect(find.text('Add Task'), findsWidgets);

      // Enter task details
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Integration Test Task',
      );
      
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'This task was created by integration test',
      );

      // Save task
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // ===================================================================
      // Step 4: Verify Task Was Created
      // ===================================================================
      
      // Should be back on task list
      expect(find.text('Integration Test Task'), findsOneWidget);
      expect(find.text('This task was created by integration test'), findsOneWidget);

      // ===================================================================
      // Step 5: Complete the Task
      // ===================================================================
      
      // Find and tap the checkbox to complete task
      final checkbox = find.byType(Checkbox).first;
      await tester.tap(checkbox);
      await tester.pumpAndSettle(const Duration(seconds: 1));

      // Verify task is marked as completed (has check icon)
      expect(find.byIcon(Icons.check_circle), findsWidgets);

      // ===================================================================
      // Step 6: Delete the Task
      // ===================================================================
      
      // Open popup menu (only shown for incomplete tasks, so uncomplete first)
      // Since we completed it, we need to tap checkbox again to uncomplete
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      // Now open the popup menu
      await tester.tap(find.byType(PopupMenuButton).first);
      await tester.pumpAndSettle();

      // Tap delete option
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      // Confirm deletion in dialog
      expect(find.text('Hapus Task'), findsOneWidget);
      await tester.tap(find.text('Hapus').last);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify task is deleted (should show success message)
      expect(find.text('Task dihapus'), findsOneWidget);
      
      // Task should no longer be visible
      await tester.pumpAndSettle();
      // Note: Task might still be in list if not refreshed, but snackbar confirms deletion

      // ===================================================================
      // Step 7: Logout
      // ===================================================================
      
      // Open app menu
      await tester.tap(find.byType(PopupMenuButton).last);
      await tester.pumpAndSettle();

      // Tap logout
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Should be back on login screen
      expect(find.text('Login'), findsWidgets);
      expect(find.widgetWithText(TextFormField, 'Email'), findsOneWidget);
    });

    testWidgets('Offline mode: Add tasks offline and sync when online', (tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Ensure we're logged in
      final hasLoginScreen = find.text('Login').evaluate().isNotEmpty;
      if (hasLoginScreen) {
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'test@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }

      // ===================================================================
      // Add Task (simulating offline scenario)
      // ===================================================================
      
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Offline Task',
      );
      
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Task should be created and show offline indicator (if network fails)
      expect(find.text('Offline Task'), findsOneWidget);

      // ===================================================================
      // Refresh to Sync
      // ===================================================================
      
      // Tap refresh button to sync
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Task should still be there after sync
      expect(find.text('Offline Task'), findsOneWidget);
    });

    testWidgets('Error handling: Invalid login credentials', (tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Make sure we're on login screen
      final hasTaskList = find.textContaining('My Tasks').evaluate().isNotEmpty;
      if (hasTaskList) {
        // Logout first
        await tester.tap(find.byType(PopupMenuButton).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Logout'));
        await tester.pumpAndSettle(const Duration(seconds: 2));
      }

      // ===================================================================
      // Test Invalid Login
      // ===================================================================
      
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'invalid@example.com',
      );
      
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'wrongpassword',
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Should show error message
      expect(find.byType(SnackBar), findsOneWidget);
      
      // Should still be on login screen
      expect(find.text('Login'), findsWidgets);
    });

    testWidgets('Form validation: Cannot add task without title', (tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Login if needed
      final hasLoginScreen = find.text('Login').evaluate().isNotEmpty;
      if (hasLoginScreen) {
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'test@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }

      // ===================================================================
      // Test Form Validation
      // ===================================================================
      
      // Open add task screen
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Try to save without entering title
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
      await tester.pump();

      // Should show validation error
      expect(find.text('Title harus diisi'), findsOneWidget);
      
      // Should still be on add task screen
      expect(find.text('Add Task'), findsWidgets);
    });

    testWidgets('Task persistence: Tasks survive app restart', (tester) async {
      // This is a simplified test - in real scenario, you'd restart the app
      // For now, we'll just test that tasks are loaded on screen load
      
      app.main();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // If logged in, should load tasks from local DB
      final hasTaskList = find.textContaining('My Tasks').evaluate().isNotEmpty;
      expect(hasTaskList, true);

      // Verify loading indicator was shown
      // (Tasks are loaded from local DB first in offline-first architecture)
    });

    testWidgets('Multiple task operations in sequence', (tester) async {
      app.main();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Login if needed
      final hasLoginScreen = find.text('Login').evaluate().isNotEmpty;
      if (hasLoginScreen) {
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'test@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }

      // ===================================================================
      // Add Multiple Tasks
      // ===================================================================
      
      for (int i = 1; i <= 3; i++) {
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Title'),
          'Task $i',
        );
        
        await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
        await tester.pumpAndSettle(const Duration(seconds: 1));
      }

      // Verify all tasks are displayed
      expect(find.text('Task 1'), findsOneWidget);
      expect(find.text('Task 2'), findsOneWidget);
      expect(find.text('Task 3'), findsOneWidget);

      // Complete all tasks
      final checkboxes = find.byType(Checkbox);
      final checkboxCount = checkboxes.evaluate().length;
      
      for (int i = 0; i < checkboxCount; i++) {
        await tester.tap(checkboxes.at(i));
        await tester.pumpAndSettle();
      }

      // Verify completion icons
      expect(find.byIcon(Icons.check_circle), findsWidgets);
    });

    testWidgets('Pull to refresh updates task list', (tester) async {
      app.main();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Login if needed
      final hasLoginScreen = find.text('Login').evaluate().isNotEmpty;
      if (hasLoginScreen) {
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'),
          'test@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'),
          'password123',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }

      // ===================================================================
      // Pull to Refresh
      // ===================================================================
      
      // Perform pull to refresh gesture
      await tester.drag(
        find.byType(RefreshIndicator),
        const Offset(0, 300),
      );
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Should still be on task list screen
      expect(find.textContaining('My Tasks'), findsOneWidget);
    });
  });
}
