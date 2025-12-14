# Flutter Testing Assignment - P11

## 📋 Assignment Overview
Comprehensive testing implementation for the Flutter Supabase application covering:
- Unit Tests (Models, Providers, Services)
- Widget Tests (UI Components)
- Integration Tests (Complete User Flows)

## 🧪 Testing Structure

### Unit Tests (`test/`)

#### 1. Model Tests
- **File**: `test/models/task_test.dart`
- **Coverage**:
  - JSON serialization/deserialization (API)
  - SQLite map conversion
  - CopyWith method
  - Edge cases (empty strings, special characters, unicode)
  - Null/missing field handling

#### 2. Provider Tests
- **File**: `test/providers/task_provider_test.dart`
- **Coverage**:
  - Authentication (login, register, logout, session)
  - Task loading (offline-first strategy)
  - CRUD operations (add, update, toggle, delete)
  - Error handling
  - Sync status tracking

#### 3. API Service Tests
- **File**: `test/api/task_api_test.dart`
- **Coverage**:
  - Session management (save, load, clear)
  - Response parsing
  - URL building
  - Error scenarios
  - Edge cases

#### 4. Local Database Tests
- **File**: `test/local/task_local_db_test.dart`
- **Coverage**:
  - Database initialization
  - CRUD operations
  - Query operations (unsynced tasks)
  - Replace all tasks (sync)
  - Data integrity
  - Concurrent operations
  - Special characters and unicode

### Widget Tests (`test/screens/`)

#### 1. Login Screen Tests
- **File**: `test/screens/login_screen_test.dart`
- **Coverage**:
  - UI rendering (forms, buttons, fields)
  - Form validation (email, password)
  - Login/Register mode switching
  - Password visibility toggle
  - Authentication flow
  - Error message display
  - Loading states

#### 2. Task List Screen Tests
- **File**: `test/screens/task_list_screen_test.dart`
- **Coverage**:
  - Task list display
  - Empty state
  - Loading indicator
  - Sync status indicators
  - Task completion toggle
  - Delete confirmation dialog
  - Pull to refresh
  - Error handling
  - Logout functionality

#### 3. Add Task Screen Tests
- **File**: `test/screens/add_task_screen_test.dart`
- **Coverage**:
  - Form rendering
  - Title validation
  - Optional description
  - Save functionality (both buttons)
  - Success/Error handling
  - Text trimming
  - Edge cases (long text, special chars, unicode)

### Integration Tests (`integration_test/`)

#### Complete User Flows
- **File**: `integration_test/app_test.dart`
- **Coverage**:
  - Complete flow: Login → Add Task → Complete → Delete → Logout
  - Offline mode: Add tasks offline and sync
  - Error handling: Invalid credentials
  - Form validation: Empty fields
  - Task persistence
  - Multiple task operations
  - Pull to refresh

## 🛠️ Setup Instructions

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Generate Mock Files
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. Run Tests

#### Run All Unit Tests
```bash
flutter test
```

#### Run Specific Test File
```bash
flutter test test/models/task_test.dart
flutter test test/providers/task_provider_test.dart
```

#### Run Widget Tests
```bash
flutter test test/screens/
```

#### Run Integration Tests
```bash
flutter test integration_test/app_test.dart
```

#### Run with Coverage
```bash
flutter test --coverage
```

## 📊 Test Coverage

### Unit Tests
- ✅ Task Model: Complete coverage (JSON, Map, CopyWith, Edge cases)
- ✅ TaskProvider: Authentication, CRUD, Error handling, Sync
- ✅ TaskApiService: Session, Parsing, Error scenarios
- ✅ TaskLocalDb: Database operations, Data integrity

### Widget Tests
- ✅ LoginScreen: Validation, Authentication flows, UI states
- ✅ TaskListScreen: Display, Interactions, Sync status, Error handling
- ✅ AddTaskScreen: Form validation, Save operations, Edge cases

### Integration Tests
- ✅ Complete user flows
- ✅ Offline-first scenarios
- ✅ Error handling
- ✅ Form validation
- ✅ Multi-task operations

## 🎯 Testing Highlights

### 1. Comprehensive Coverage
- All critical paths tested
- Edge cases handled
- Error scenarios covered
- User experience validated

### 2. Mocking Strategy
- TaskProvider mocked for widget tests
- TaskApiService mocked for provider tests
- TaskLocalDb mocked for provider tests
- In-memory database for local DB tests

### 3. Test Organization
- Clear test group structure
- Descriptive test names
- Arrange-Act-Assert pattern
- Setup and teardown properly handled

### 4. Edge Cases Tested
- Empty strings
- Very long text (1000+ characters)
- Special characters (!@#$%^&*())
- Unicode characters (任務, 你好, مرحبا, emojis)
- Null/missing values
- Network errors
- Concurrent operations

## 📝 Test Examples

### Unit Test Example
```dart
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
});
```

### Widget Test Example
```dart
testWidgets('should show error when email is invalid', (tester) async {
  await tester.pumpWidget(createTestWidget());
  
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Email'),
    'invalid-email',
  );
  await tester.tap(find.byType(ElevatedButton));
  await tester.pump();
  
  expect(find.text('Email tidak valid'), findsOneWidget);
});
```

### Integration Test Example
```dart
testWidgets('Complete user flow: Login -> Add Task -> Complete -> Delete', 
    (tester) async {
  app.main();
  await tester.pumpAndSettle();
  
  // Login
  await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'test@example.com');
  await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
  await tester.pumpAndSettle();
  
  // Add Task
  await tester.tap(find.byType(FloatingActionButton));
  await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'Test Task');
  await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
  await tester.pumpAndSettle();
  
  // Verify task created
  expect(find.text('Test Task'), findsOneWidget);
});
```

## 🐛 Known Limitations

### API Service Tests
The current implementation doesn't use dependency injection for the HTTP client, making it difficult to fully mock HTTP requests. Future improvements should:
1. Inject http.Client into TaskApiService
2. Mock HTTP responses for complete test coverage
3. Test actual network calls with integration tests

### Integration Tests
Integration tests require:
1. A test Supabase instance or mocked backend
2. Proper test data cleanup between runs
3. Network connectivity for full sync testing

## ✅ Test Results

All tests are designed to:
- Run independently (no test interdependence)
- Clean up after themselves
- Use mocks to avoid external dependencies
- Cover happy paths and error scenarios
- Validate user experience

## 🚀 Running Tests in CI/CD

For continuous integration, add to your workflow:

```yaml
- name: Run Tests
  run: |
    flutter pub get
    flutter pub run build_runner build
    flutter test --coverage
    
- name: Upload Coverage
  uses: codecov/codecov-action@v3
  with:
    files: ./coverage/lcov.info
```

## 📚 Additional Resources

- [Flutter Testing Documentation](https://docs.flutter.dev/testing)
- [Mockito Package](https://pub.dev/packages/mockito)
- [Integration Testing](https://docs.flutter.dev/testing/integration-tests)

## 👨‍💻 Author
[Your Name]
[Your Class/Student ID]

## 📅 Submission Date
December 15, 2025
