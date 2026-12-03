import 'package:art_seminar/core/api/api_client.dart';
import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/features/account/account_model.dart';
import 'package:art_seminar/features/account/fake_account_repository.dart';
import 'package:art_seminar/features/artworks/fake_artwork_repository.dart';
import 'package:art_seminar/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('401 closes detail and the entire protected route stack', (
    tester,
  ) async {
    final store = FakeAccountRepository();
    final account = AccountModel(store);
    await account.restore();
    await tester.pumpWidget(
      ArtSeminar(account: account, artworks: FakeArtworkRepository()),
    );
    expect(find.text('Коллекция'), findsNothing);
    await tester.ensureVisible(find.text('Войти'));
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text('Коллекция'), findsOneWidget);
    await tester.ensureVisible(find.text('Water Lilies'));
    await tester.tap(find.text('Water Lilies'));
    await tester.pumpAndSettle();
    expect(
      Navigator.canPop(tester.element(find.text('Water Lilies').first)),
      isTrue,
    );
    final api = ApiClient(
      MockClient((_) async => http.Response('', 401)),
      host: 'api.artic.edu',
      onUnauthorized: account.expire,
    );
    await expectLater(
      api.get('/api/v1/artworks/16568'),
      throwsA(isA<UnauthorizedException>()),
    );
    api.close();
    await tester.pumpAndSettle();
    expect(await store.hasSession(), isFalse);
    expect(find.text('Войти'), findsOneWidget);
    expect(find.textContaining('401'), findsOneWidget);
    expect(Navigator.canPop(tester.element(find.text('Войти'))), isFalse);
    expect(find.text('Water Lilies', skipOffstage: false), findsNothing);
  });

  testWidgets('restored session opens catalogue with saved theme', (
    tester,
  ) async {
    final store = FakeAccountRepository();
    final first = AccountModel(store);
    await first.signIn('guide@example.org', 'gallery');
    await first.setDarkMode(true);
    final restarted = AccountModel(store);
    await restarted.restore();
    await tester.pumpWidget(
      ArtSeminar(account: restarted, artworks: FakeArtworkRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Войти'), findsNothing);
    final context = tester.element(find.text('Коллекция'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
