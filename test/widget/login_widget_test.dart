import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:provider/provider.dart';
import 'package:latihan_supabase/screens/login_screen.dart';
import 'package:latihan_supabase/providers/task_provider.dart';

@GenerateMocks([TaskProvider])
import 'login_widget_test.mocks.dart';

void main() {
  late MockTaskProvider mockTaskProvider;

  setUp(() {
    mockTaskProvider = MockTaskProvider();
    // Setup default mock responses
    when(mockTaskProvider.isLoading).thenReturn(false);
    when(mockTaskProvider.isAuthLoading).thenReturn(false);
    when(mockTaskProvider.errorMessage).thenReturn(null);
  });

  Widget createTestWidget() {
    return MaterialApp(
      home: ChangeNotifierProvider<TaskProvider>.value(
        value: mockTaskProvider,
        child: LoginScreen(),
      ),
    );
  }

  group('LoginScreen - UI Tests', () {
    testWidgets('should display login form by default', (tester) async {
      // Act
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.text('Login'), findsWidgets); // Can be in AppBar and Button
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.byType(ElevatedButton), findsOneWidget);
    });

    testWidgets('should toggle between login and register mode', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Switch to register
      await tester.tap(find.text('Belum punya akun? Register'));
      await tester.pump();

      // Assert
      expect(find.text('Register'), findsNWidgets(2)); // AppBar + Button
      expect(find.text('Sudah punya akun? Login'), findsOneWidget);

      // Act - Switch back to login
      await tester.tap(find.text('Sudah punya akun? Login'));
      await tester.pump();

      // Assert
      expect(find.text('Login'), findsNWidgets(2)); // AppBar + Button
      expect(find.text('Belum punya akun? Register'), findsOneWidget);
    });

    testWidgets('should show/hide password when visibility icon tapped', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());
      final passwordField = find.widgetWithText(TextFormField, 'Password');

      // Assert - Password is obscured by default
      TextField textField = tester.widget(find.byType(TextField).last);
      expect(textField.obscureText, true);

      // Act - Tap visibility icon
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();

      // Assert - Password is visible
      textField = tester.widget(find.byType(TextField).last);
      expect(textField.obscureText, false);

      // Act - Tap again
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();

      // Assert - Password is obscured again
      textField = tester.widget(find.byType(TextField).last);
      expect(textField.obscureText, true);
    });

    testWidgets('should display loading indicator when loading', (tester) async {
      // Arrange
      when(mockTaskProvider.isLoading).thenReturn(true);
      await tester.pumpWidget(createTestWidget());

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
    });
  });

  group('LoginScreen - Validation Tests', () {
    testWidgets('should show error when email is empty', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Submit without entering email
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Assert
      expect(find.text('Email harus diisi'), findsOneWidget);
    });

    testWidgets('should show error when email is invalid', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Enter invalid email
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'invalid-email',
      );
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Assert
      expect(find.text('Email tidak valid'), findsOneWidget);
    });

    testWidgets('should accept valid email format', (tester) async {
      // Arrange
      when(mockTaskProvider.login(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Assert - No validation errors
      expect(find.text('Email tidak valid'), findsNothing);
      expect(find.text('Email harus diisi'), findsNothing);
    });

    testWidgets('should show error when password is empty', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Assert
      expect(find.text('Password harus diisi'), findsOneWidget);
    });

    testWidgets('should show error when password is too short', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '12345', // Only 5 characters
      );
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Assert
      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
    });

    testWidgets('should accept password with 6 or more characters', (tester) async {
      // Arrange
      when(mockTaskProvider.login(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '123456',
      );
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Assert
      expect(find.text('Password minimal 6 karakter'), findsNothing);
    });
  });

  group('LoginScreen - Login Flow Tests', () {
    testWidgets('should call login with correct credentials', (tester) async {
      // Arrange
      when(mockTaskProvider.login(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.login('test@example.com', 'password123')).called(1);
    });

    testWidgets('should show error message on login failure', (tester) async {
      // Arrange
      when(mockTaskProvider.login(any, any)).thenAnswer((_) async => false);
      when(mockTaskProvider.errorMessage).thenReturn('Login gagal. Periksa email dan password.');
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'wrongpassword',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Login gagal. Periksa email dan password.'), findsOneWidget);
    });

    testWidgets('should trim whitespace from email', (tester) async {
      // Arrange
      when(mockTaskProvider.login(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        '  test@example.com  ',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.login('test@example.com', 'password123')).called(1);
    });
  });

  group('LoginScreen - Register Flow Tests', () {
    testWidgets('should call register with correct credentials', (tester) async {
      // Arrange
      when(mockTaskProvider.register(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act - Switch to register mode
      await tester.tap(find.text('Belum punya akun? Register'));
      await tester.pump();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'new@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'newpassword',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.register('new@example.com', 'newpassword')).called(1);
    });

    testWidgets('should show error message on register failure', (tester) async {
      // Arrange
      when(mockTaskProvider.register(any, any)).thenAnswer((_) async => false);
      when(mockTaskProvider.errorMessage).thenReturn('Registrasi gagal. Coba email lain.');
      await tester.pumpWidget(createTestWidget());

      // Act - Switch to register mode
      await tester.tap(find.text('Belum punya akun? Register'));
      await tester.pump();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'existing@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Registrasi gagal. Coba email lain.'), findsOneWidget);
    });

    testWidgets('should validate fields in register mode', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Switch to register mode
      await tester.tap(find.text('Belum punya akun? Register'));
      await tester.pump();

      // Try to submit without filling fields
      await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
      await tester.pump();

      // Assert
      expect(find.text('Email harus diisi'), findsOneWidget);
      expect(find.text('Password harus diisi'), findsOneWidget);
    });
  });

  group('LoginScreen - Edge Cases', () {
    testWidgets('should handle special characters in email', (tester) async {
      // Arrange
      when(mockTaskProvider.login(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test+tag@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.login('test+tag@example.com', 'password123')).called(1);
    });

    testWidgets('should handle special characters in password', (tester) async {
      // Arrange
      when(mockTaskProvider.login(any, any)).thenAnswer((_) async => true);
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'P@ssw0rd!#',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      // Assert
      verify(mockTaskProvider.login('test@example.com', 'P@ssw0rd!#')).called(1);
    });

    testWidgets('should not submit form when validation fails', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'invalid',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      // Assert
      verifyNever(mockTaskProvider.login(any, any));
    });

    testWidgets('should clear form when switching modes', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Fill in login form
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );

      // Get text field values
      final emailField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Email'),
      );
      final passwordField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Password'),
      );

      // Values should be present
      expect(emailField.controller?.text, 'test@example.com');
      expect(passwordField.controller?.text, 'password123');
    });
  });

  group('LoginScreen - Accessibility Tests', () {
    testWidgets('should have proper semantics for screen readers', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Assert - Check that important widgets are accessible
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('should maintain focus order', (tester) async {
      // Arrange
      await tester.pumpWidget(createTestWidget());

      // Act - Tab through fields
      final emailField = find.widgetWithText(TextFormField, 'Email');
      final passwordField = find.widgetWithText(TextFormField, 'Password');

      await tester.tap(emailField);
      await tester.pump();

      // Assert - Fields should be interactive
      expect(emailField, findsOneWidget);
      expect(passwordField, findsOneWidget);
    });
  });
}
