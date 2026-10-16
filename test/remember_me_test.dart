import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/constants/key_constants.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/network/services/secure_store_services.dart';
import 'package:giveandtake/features/auth/data/models/auth_response_model.dart';
import 'package:giveandtake/features/auth/data/models/login_request_model.dart';
import 'package:giveandtake/features/auth/data/models/user_model.dart';
import 'package:giveandtake/features/auth/domain/repo/auth_repo.dart';
import 'package:giveandtake/features/auth/presentation/controller/auth_controller.dart';
import 'package:giveandtake/features/auth/presentation/screens/login_screen.dart';
import 'package:giveandtake/features/company/presentation/controller/company_account_controller.dart';
import 'package:giveandtake/features/recruiter_account/domain/repo/repo.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/recruiter_controller.dart';

class _AuthRepo implements AuthRepository {
  LoginRequestModel? lastRequest;
  bool fail = false;

  @override
  NetworkResult<AuthResponseData> login(LoginRequestModel request) async {
    lastRequest = request;
    if (fail) {
      return const Left(
        UnauthorizedFailure(message: 'Invalid email or password'),
      );
    }
    return Right(
      ServerSuccess(
        data: AuthResponseData(
          accessToken: 'access',
          refreshToken: 'refresh',
          user: UserModel.fromJson({'_id': 'user', 'role': 'company'}),
        ),
        message: 'OK',
        statusCode: 200,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Company extends GetxController implements CompanyAccountController {
  @override
  Future<void> navigateFromElevatorPitch({bool clearStack = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecruiterRepo implements Repo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();
  final secureStore = SecureStoreServices();
  late _AuthRepo repo;
  late AuthController auth;
  late AuthStorageService authStorage;

  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
    repo = _AuthRepo();
    authStorage = AuthStorageService();
    auth = Get.put(AuthController(repo, authStorage));
    Get.put<CompanyAccountController>(_Company());
  });
  tearDown(() => Get.reset());

  Future<void> mountLogin(WidgetTester tester, TargetPlatform platform) async {
    tester.view.physicalSize = const Size(900, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: ThemeData(platform: platform),
        home: const LoginScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder emailField() => find.byType(TextFormField).at(0);
  Finder passwordField() => find.byType(TextFormField).at(1);
  String fieldValue(WidgetTester tester, Finder field) =>
      tester.widget<TextFormField>(field).controller!.text;
  bool checked(WidgetTester tester) =>
      tester.widget<Checkbox>(find.byType(Checkbox)).value!;

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('$platform remembers email after successful login and logout', (
      tester,
    ) async {
      await mountLogin(tester, platform);
      expect(checked(tester), false);
      await tester.enterText(emailField(), 'Person@Example.com');
      await tester.enterText(passwordField(), ' Secret123! ');
      await tester.tap(find.text('Remember Me'));
      await tester.pump();
      expect(checked(tester), true);
      expect(find.text('Clear saved credentials'), findsOneWidget);
      // Toggling alone must not persist an unsuccessful login.
      expect(await storage.read(key: 'email'), isNull);
      await submit(tester);
      expect(repo.lastRequest!.toJson(), {
        'email': 'person@example.com',
        'password': ' Secret123! ',
        'rememberMe': true,
      });
      expect(await storage.read(key: 'email'), 'person@example.com');
      expect(await storage.read(key: 'password'), isNull);
      await storage.write(key: 'previewConfirmed', value: 'true');
      await auth.logout();
      await tester.pumpAndSettle();
      expect(await authStorage.getAccessToken(), isNull);
      expect(await authStorage.getRefreshToken(), isNull);
      expect(await authStorage.getUserId(), isNull);
      expect(await storage.read(key: 'previewConfirmed'), isNull);
      expect(checked(tester), true);
      expect(fieldValue(tester, emailField()), 'person@example.com');
      expect(fieldValue(tester, passwordField()), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '$platform clear saved credentials unchecks without clearing typed fields',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          'email': 'saved@example.com',
          'rememberMe': 'true',
          'password': 'legacy',
        });
        await mountLogin(tester, platform);
        expect(checked(tester), true);
        expect(fieldValue(tester, emailField()), 'saved@example.com');
        expect(fieldValue(tester, passwordField()), isEmpty);
        expect(await storage.read(key: 'password'), isNull);
        await tester.enterText(passwordField(), 'Typed123!');
        await tester.tap(find.text('Clear saved credentials'));
        await tester.pumpAndSettle();
        expect(checked(tester), false);
        expect(fieldValue(tester, emailField()), 'saved@example.com');
        expect(fieldValue(tester, passwordField()), 'Typed123!');
        expect(await storage.read(key: 'email'), isNull);
        expect(await storage.read(key: 'rememberMe'), isNull);
        expect(find.text('Clear saved credentials'), findsNothing);
      },
    );

    testWidgets(
      '$platform unchecked login clears saved email only after success',
      (tester) async {
        await secureStore.saveRememberedEmail(
          'saved@example.com',
          rememberMe: true,
        );
        await mountLogin(tester, platform);
        await tester.tap(find.byType(Checkbox));
        await tester.enterText(emailField(), 'different@example.com');
        await tester.enterText(passwordField(), 'Wrong123!');
        repo.fail = true;
        await submit(tester);
        expect(repo.lastRequest!.rememberMe, false);
        expect(await secureStore.loadRememberedEmail(), 'saved@example.com');
        repo.fail = false;
        await submit(tester);
        expect(await storage.read(key: 'email'), isNull);
        expect(await storage.read(key: 'rememberMe'), isNull);
        expect(await storage.read(key: 'password'), isNull);
      },
    );

    testWidgets('$platform recruiter logout preserves saved email', (
      tester,
    ) async {
      await secureStore.saveRememberedEmail(
        'recruiter@example.com',
        rememberMe: true,
      );
      await authStorage.storeAuthData(
        accessToken: 'access',
        refreshToken: 'refresh',
        userId: 'user',
        userRole: 'recruiter',
      );
      await mountLogin(tester, platform);
      final recruiter = RecruiterController(_RecruiterRepo(), authStorage);
      await recruiter.logout();
      await tester.pumpAndSettle();
      expect(await authStorage.getAccessToken(), isNull);
      expect(await authStorage.getRefreshToken(), isNull);
      expect(await authStorage.getUserId(), isNull);
      expect(checked(tester), true);
      expect(fieldValue(tester, emailField()), 'recruiter@example.com');
      expect(fieldValue(tester, passwordField()), isEmpty);
    });
  }

  testWidgets('an email without Remember Me is not restored', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'email': 'stale@example.com',
      'password': 'legacy',
    });
    await mountLogin(tester, TargetPlatform.android);
    expect(checked(tester), false);
    expect(fieldValue(tester, emailField()), isEmpty);
    expect(fieldValue(tester, passwordField()), isEmpty);
    expect(await storage.read(key: 'password'), isNull);
  });

  test('full storage deletion remains available', () async {
    await secureStore.saveRememberedEmail(
      'saved@example.com',
      rememberMe: true,
    );
    await storage.write(key: KeyConstants.accessToken, value: 'access');
    await secureStore.deleteAllData();
    expect(await storage.readAll(), isEmpty);
  });
}
