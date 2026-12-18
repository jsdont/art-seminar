import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/core/env.dart';
import 'package:art_seminar/features/account/account_model.dart';
import 'package:art_seminar/features/account/demo_account_repository.dart';
import 'package:art_seminar/features/account/fake_account_repository.dart';
import 'package:art_seminar/features/account/login_screen.dart';
import 'package:art_seminar/features/account/profile.dart';
import 'package:art_seminar/features/account/profile_camera.dart';
import 'package:art_seminar/features/account/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

class TestCamera extends ProfileCamera {
  PermissionStatus status = PermissionStatus.granted;
  int requests = 0;
  int opened = 0;
  int captures = 0;

  @override
  Future<PermissionStatus> request() async {
    requests++;
    return status;
  }

  @override
  Future<String?> capture() async {
    captures++;
    return null;
  }

  @override
  Future<bool> openSettings() async {
    opened++;
    return true;
  }
}

void main() {
  late FakeAccountRepository repo;
  late AccountModel model;
  late TestCamera camera;

  setUp(() {
    repo = FakeAccountRepository();
    model = AccountModel(repo);
    camera = TestCamera();
  });

  Future<void> signIn() =>
      model.signIn(DemoAccountRepository.email, DemoAccountRepository.password);

  Future<void> render(
    WidgetTester tester, {
    bool login = false,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: login
                  ? const LoginScreen()
                  : Scaffold(body: ProfileScreen(camera: camera)),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final button = find.text(text).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  test('profile defaults and an immutable JSON round trip', () {
    final initial = Profile.fromJson({});
    final changed = initial.copyWith(darkMode: true, photoPath: 'image.jpg');
    expect(initial.darkMode, false);
    expect(Profile.fromJson(changed.toJson()).toJson(), changed.toJson());
  });

  test('profile rejects a wrong type or unknown filter', () {
    expect(() => Profile.fromJson({'darkMode': 'yes'}), throwsFormatException);
    expect(
      () => Profile.fromJson({'defaultFilter': 'private'}),
      throwsFormatException,
    );
  });

  test('a new model restores the session, theme, filter and photo', () async {
    await signIn();
    await model.setDarkMode(true);
    await model.setPublicDomain(true);
    await model.changePhoto('image.jpg');
    final reopened = AccountModel(repo);
    await reopened.restore();
    expect(reopened.signedIn, true);
    expect(reopened.darkMode, true);
    expect(reopened.defaultFilter, 'publicDomain');
    expect(reopened.photoPath, 'image.jpg');
  });

  test(
    'a failed write keeps the saved settings and a retry succeeds',
    () async {
      repo.failure = const NoConnectionException();
      await model.setDarkMode(true);
      expect(model.darkMode, false);
      expect(model.message, contains('связи'));
      repo.failure = null;
      await model.setDarkMode(true);
      expect(model.darkMode, true);
      expect(model.message, isNull);
    },
  );

  test('a second sign in is ignored while the first one is pending', () async {
    final first = signIn();
    expect(model.busy, true);
    await model.signIn('wrong', 'wrong');
    await first;
    expect(model.signedIn, true);
    expect(model.message, isNull);
    expect(model.busy, false);
  });

  test(
    'expiry closes the gate even during a write and removes the session',
    () async {
      await signIn();
      final write = model.setDarkMode(true);
      await model.expire();
      await write;
      expect(model.signedIn, false);
      expect(model.message, contains('401'));
      expect(await repo.hasSession(), false);
    },
  );

  testWidgets('login validates, rejects wrong credentials and recovers', (
    tester,
  ) async {
    await render(tester, login: true);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'invalid');
    await tester.enterText(fields.last, '');
    await tap(tester, 'Войти');
    expect(find.text('Проверьте адрес почты'), findsOneWidget);
    expect(find.text('Введите пароль'), findsOneWidget);
    await tap(tester, 'Заполнить демо-данные');
    await tester.enterText(fields.last, 'wrong');
    await tap(tester, 'Войти');
    expect(model.signedIn, false);
    expect(find.textContaining('Проверьте почту и пароль'), findsOneWidget);
    await tap(tester, 'Заполнить демо-данные');
    await tap(tester, 'Войти');
    expect(model.signedIn, true);
  });

  testWidgets('login remains usable with large text and the keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.reset);
    await render(tester, login: true, scale: 2);
    await tap(tester, 'Войти');
    expect(model.signedIn, true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign out requires a confirmation', (tester) async {
    await signIn();
    await render(tester);
    await tap(tester, 'Выйти');
    await tap(tester, 'Отмена');
    expect(model.signedIn, true);
    await tap(tester, 'Выйти');
    await tap(tester, 'Выйти');
    expect(model.signedIn, false);
    expect(await repo.hasSession(), false);
  });

  testWidgets('permission is requested on tap and cancel keeps the old photo', (
    tester,
  ) async {
    await model.changePhoto('old.jpg');
    await render(tester);
    expect(camera.requests, 0);
    await tap(tester, 'Сменить фото');
    expect(camera.captures, 1);
    expect(model.photoPath, 'old.jpg');
  });

  testWidgets('permanent denial opens settings only after confirmation', (
    tester,
  ) async {
    camera.status = PermissionStatus.permanentlyDenied;
    await render(tester);
    await tester.tap(find.text('Сделать фото'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(camera.opened, 0);
    await tap(tester, 'Настройки');
    expect(camera.opened, 1);
    expect(camera.captures, 0);
  });

  testWidgets('profile switches to two columns at 600 and fits large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final width in [320.0, 599.0, 600.0]) {
      tester.view.physicalSize = Size(width, 720);
      await render(tester, scale: 2);
      await tester.pumpAndSettle();
      final photo = tester.getCenter(find.byType(CircleAvatar));
      final settings = tester.getCenter(find.byType(Card));
      expect(photo.dx < settings.dx, width >= 600);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('About shows the build, mode and API host', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Art Seminar',
      packageName: 'test.app',
      version: '2.0.1',
      buildNumber: '9',
      buildSignature: '',
    );
    await render(tester);
    await tap(tester, 'О приложении');
    expect(find.text('2.0.1 (9)'), findsOneWidget);
    expect(find.text('debug'), findsOneWidget);
    expect(find.text(Env.name), findsOneWidget);
    expect(find.text(Env.host), findsOneWidget);
    expect(find.text('Лицензии'), findsOneWidget);
  });
}
