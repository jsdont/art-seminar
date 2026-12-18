import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:art_seminar/core/api/api_client.dart';
import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/core/storage/session_store.dart';
import 'package:art_seminar/features/account/account_model.dart';
import 'package:art_seminar/features/account/fake_account_repository.dart';
import 'package:art_seminar/features/agenda/agenda_entry_card.dart';
import 'package:art_seminar/features/agenda/agenda_entry.dart';
import 'package:art_seminar/features/agenda/agenda_model.dart';
import 'package:art_seminar/features/agenda/agenda_repository.dart';
import 'package:art_seminar/features/agenda/agenda_screen.dart';
import 'package:art_seminar/features/agenda/agenda_slot.dart';
import 'package:art_seminar/features/agenda/fake_agenda_repository.dart';
import 'package:art_seminar/features/agenda/http_agenda_repository.dart';
import 'package:art_seminar/features/agenda/slot_form_screen.dart';
import 'package:art_seminar/features/agenda/slot_format.dart';
import 'package:art_seminar/features/agenda/timing_summary_card.dart';
import 'package:art_seminar/features/artworks/artwork.dart';
import 'package:art_seminar/features/artworks/artwork_repository.dart';
import 'package:art_seminar/features/artworks/demo_artworks.dart';
import 'package:art_seminar/features/artworks/fake_artwork_repository.dart';
import 'package:art_seminar/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _TokenStore extends Fake implements SessionStore {
  @override
  Future<String?> readToken() async => 'agenda-token';
}

class _CustomArtworkRepo implements ArtworkRepository {
  _CustomArtworkRepo(this.onGetByIds);

  final Future<List<Artwork>> Function(List<int> ids) onGetByIds;

  @override
  Future<Artwork> getById(int id) async => throw const NotFoundException();

  @override
  Future<List<Artwork>> getByIds(List<int> ids) => onGetByIds(ids);

  @override
  Future<SearchResult> search(String query, {bool publicOnly = false}) async =>
      (
        items: const <Artwork>[],
        stale: false,
        query: query,
        publicOnly: publicOnly,
      );
}

void main() {
  Widget agendaHost(
    AgendaModel model, {
    VoidCallback? onPickArtwork,
    double scale = 1,
  }) {
    return ChangeNotifierProvider.value(
      value: model,
      child: MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: Scaffold(body: AgendaScreen(onPickArtwork: onPickArtwork)),
          ),
        ),
      ),
    );
  }

  Widget formHost(
    AgendaModel model, {
    AgendaSlot? editing,
    Artwork? artwork,
    String initialDate = '2026-12-14',
    int initialPosition = 1,
    double scale = 1,
  }) {
    return ChangeNotifierProvider.value(
      value: model,
      child: MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: SlotFormScreen(
              editing: editing,
              artwork: artwork,
              initialDate: initialDate,
              initialPosition: initialPosition,
            ),
          ),
        ),
      ),
    );
  }

  group('Domain and timing rules', () {
    test('AgendaSlot round-trips JSON and rejects invalid field values', () {
      const slot = AgendaSlot(
        id: 'slot-1',
        artworkId: 16568,
        seminarDate: '2026-12-14',
        position: 1,
        speaker: 'Алина',
        minutes: 15,
        format: SlotFormat.discussion,
        question: 'Где вода?',
      );
      final map = slot.toJson();
      expect(map['id'], 'slot-1');
      expect(slot.toJson(includeId: false).containsKey('id'), isFalse);

      final decoded = AgendaSlot.fromJson(map);
      expect(decoded.id, 'slot-1');
      expect(decoded.artworkId, 16568);
      expect(decoded.format, SlotFormat.discussion);
      expect(decoded.question, 'Где вода?');

      expect(
        () => AgendaSlot.fromJson({...map, 'seminarDate': '14.12.2026'}),
        throwsFormatException,
      );
      expect(
        () => AgendaSlot.fromJson({...map, 'position': 0}),
        throwsFormatException,
      );
      expect(
        () => AgendaSlot.fromJson({...map, 'speaker': '  '}),
        throwsFormatException,
      );
      expect(
        () => AgendaSlot.fromJson({...map, 'minutes': 0}),
        throwsFormatException,
      );
      expect(
        () => AgendaSlot.fromJson({...map, 'format': 'lecture'}),
        throwsFormatException,
      );
    });

    test('timing calculates 15 + 35 minutes as 5 minutes overtime', () {
      const over = AgendaTiming(15 + 35);
      expect(over.totalMinutes, 50);
      expect(over.remainingMinutes, 0);
      expect(over.overtimeMinutes, 5);
      expect(over.isOvertime, isTrue);

      const under = AgendaTiming(15 + 20);
      expect(under.remainingMinutes, 10);
      expect(under.overtimeMinutes, 0);
      expect(under.isOvertime, isFalse);

      const exact = AgendaTiming(45);
      expect(exact.remainingMinutes, 0);
      expect(exact.overtimeMinutes, 0);
      expect(exact.isOvertime, isFalse);
    });
  });

  group('HttpAgendaRepository', () {
    test('executes full CRUD with bearer token and maps errors', () async {
      final methods = <String>[];
      final repo = HttpAgendaRepository(
        ApiClient(
          MockClient((request) async {
            methods.add('${request.method} ${request.url.path}');
            expect(request.headers['Authorization'], 'Bearer agenda-token');
            if (request.method == 'GET' &&
                request.url.path == '/slots/slot-1') {
              return http.Response.bytes(
                utf8.encode(
                  jsonEncode(FakeAgendaRepository.defaultSeed.first.toJson()),
                ),
                200,
              );
            }
            if (request.method == 'GET') {
              return http.Response.bytes(
                utf8.encode(
                  jsonEncode([
                    {
                      'id': 'slot-1',
                      'artworkId': 16568,
                      'seminarDate': '2026-12-14',
                      'position': 1,
                      'speaker': 'Алина',
                      'minutes': 15,
                      'format': 'discussion',
                    },
                  ]),
                ),
                200,
              );
            }
            if (request.method == 'POST') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body.containsKey('id'), isFalse);
              return http.Response.bytes(
                utf8.encode(jsonEncode({...body, 'id': 'slot-2'})),
                201,
              );
            }
            if (request.method == 'PUT') {
              return http.Response.bytes(utf8.encode(request.body), 200);
            }
            return http.Response('', 204);
          }),
          host: '10.0.2.2:3000',
          store: _TokenStore(),
        ),
      );

      final items = await repo.listSlots();
      expect(items.single.id, 'slot-1');
      expect((await repo.getById('slot-1')).speaker, 'Алина');

      final created = await repo.createSlot(
        items.single.copyWith(id: '', position: 2, minutes: 20),
      );
      expect(created.id, 'slot-2');

      final updated = await repo.updateSlot(created.copyWith(minutes: 25));
      expect(updated.minutes, 25);

      await repo.deleteSlot('slot-2');
      expect(methods, [
        'GET /slots',
        'GET /slots/slot-1',
        'POST /slots',
        'PUT /slots/slot-2',
        'DELETE /slots/slot-2',
      ]);
    });

    test('maps 401, 404, 503, offline and bad response cleanly', () async {
      var expired = false;
      var status = 401;
      var throwSocket = false;
      var body = '[]';

      final repo = HttpAgendaRepository(
        ApiClient(
          MockClient((_) async {
            if (throwSocket) throw const SocketException('offline');
            return http.Response(body, status);
          }),
          host: '10.0.2.2:3000',
          onUnauthorized: () async => expired = true,
        ),
      );

      await expectLater(
        repo.listSlots(),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(expired, isTrue);

      status = 404;
      await expectLater(
        repo.getById('missing'),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        repo.deleteSlot('missing'),
        throwsA(isA<NotFoundException>()),
      );

      status = 503;
      await expectLater(repo.listSlots(), throwsA(isA<ServerException>()));

      status = 200;
      body = '{"not":"a-list"}';
      await expectLater(repo.listSlots(), throwsA(isA<BadResponseException>()));

      throwSocket = true;
      await expectLater(
        repo.listSlots(),
        throwsA(isA<NoConnectionException>()),
      );
    });
  });

  group('AgendaModel join and state management', () {
    test(
      'joins unordered getByIds, duplicate artworkId and missing art',
      () async {
        final agendaRepo = FakeAgendaRepository(
          seed: const [
            AgendaSlot(
              id: 's2',
              artworkId: 16568,
              seminarDate: '2026-12-14',
              position: 2,
              speaker: 'Тимур',
              minutes: 35,
              format: SlotFormat.comparison,
            ),
            AgendaSlot(
              id: 's1',
              artworkId: 16568,
              seminarDate: '2026-12-14',
              position: 1,
              speaker: 'Алина',
              minutes: 15,
              format: SlotFormat.discussion,
            ),
            AgendaSlot(
              id: 's3',
              artworkId: 999999,
              seminarDate: '2026-12-14',
              position: 3,
              speaker: 'Гость',
              minutes: 5,
              format: SlotFormat.qa,
            ),
          ],
        );
        final requestedIds = <int>[];
        final artworksRepo = _CustomArtworkRepo((ids) async {
          requestedIds.addAll(ids);
          return [demoArtworks.first];
        });

        final model = AgendaModel(agendaRepo, artworksRepo);
        await model.load();

        expect(requestedIds.toSet(), {16568, 999999});
        expect(model.entries.map((e) => e.slot.id).toList(), [
          's1',
          's2',
          's3',
        ]);
        expect(model.entries[0].artwork?.title, 'Water Lilies');
        expect(model.entries[1].artwork?.title, 'Water Lilies');
        expect(model.entries[2].artworkMissing, isTrue);
        expect(model.totalMinutes, 55);
        expect(model.overtimeMinutes, 10);
      },
    );

    test('keeps slots when museum fails and shows honest offline error on slots failure', () async {
      final agendaRepo = FakeAgendaRepository(
        failure: const NoConnectionException(),
      );
      final artworksRepo = _CustomArtworkRepo(
        (_) async => throw const ServerException(503),
      );

      final model = AgendaModel(agendaRepo, artworksRepo);
      await model.load();
      expect(model.loaded, isFalse);
      expect(model.error, isA<NoConnectionException>());

      agendaRepo.failure = null;
      await model.load();
      expect(model.loaded, isTrue);
      expect(model.error, isNull);
      expect(model.artworksUnavailable, isTrue);
      expect(model.entries, hasLength(2));
      expect(model.entries.every((e) => e.artworkMissing), isTrue);
    });

    test(
      'failed mutation keeps local state intact and moveSlot swaps order',
      () async {
        final agendaRepo = FakeAgendaRepository();
        final model = AgendaModel(agendaRepo, FakeArtworkRepository());
        await model.load();

        agendaRepo.failure = const ServerException(500);
        final ok = await model.deleteSlot('slot-1');
        expect(ok, isFalse);
        expect(model.entries, hasLength(2));
        expect(model.actionError, isA<ServerException>());

        agendaRepo.failure = null;
        final moved = await model.moveSlot('slot-2', -1);
        expect(moved, isTrue);
        expect(model.entries.map((e) => e.slot.id).toList(), [
          'slot-2',
          'slot-1',
        ]);
        expect(model.entries[0].slot.position, 1);
        expect(model.entries[1].slot.position, 2);
      },
    );

    test('disposing mid-flight ignores late load completion', () async {
      final pending = Completer<List<AgendaSlot>>();
      final model = AgendaModel(
        _DelayedAgendaRepo(pending.future),
        FakeArtworkRepository(),
      );
      final loadFuture = model.load();
      model.dispose();
      pending.complete(const []);
      await loadFuture;
    });
  });

  group('AgendaScreen and SlotFormScreen widgets', () {
    testWidgets('shows 503 error and retry restores entries with overtime', (
      tester,
    ) async {
      final repo = FakeAgendaRepository(
        seed: const [
          AgendaSlot(
            id: 'slot-1',
            artworkId: 16568,
            seminarDate: '2026-12-14',
            position: 1,
            speaker: 'Алина',
            minutes: 15,
            format: SlotFormat.discussion,
          ),
          AgendaSlot(
            id: 'slot-2',
            artworkId: 28560,
            seminarDate: '2026-12-14',
            position: 2,
            speaker: 'Тимур',
            minutes: 35,
            format: SlotFormat.comparison,
          ),
        ],
        failure: const ServerException(503),
      );
      final model = AgendaModel(repo, FakeArtworkRepository());

      await tester.pumpWidget(agendaHost(model));
      await tester.pumpAndSettle();
      expect(find.textContaining('503'), findsOneWidget);

      repo.failure = null;
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();

      expect(find.text('Water Lilies'), findsOneWidget);
      expect(find.text('50 из 45 мин'), findsOneWidget);
      expect(find.text('Перерасход 5 мин'), findsOneWidget);
    });

    testWidgets('empty day offers artwork picker action', (tester) async {
      var picked = false;
      final model = AgendaModel(
        FakeAgendaRepository(seed: const []),
        FakeArtworkRepository(),
      );

      await tester.pumpWidget(
        agendaHost(model, onPickArtwork: () => picked = true),
      );
      await tester.pumpAndSettle();

      expect(find.text('Выбрать работу'), findsOneWidget);
      await tester.tap(find.text('Выбрать работу'));
      await tester.pump();
      expect(picked, isTrue);
    });

    testWidgets('switches layout at 600px with large text and no overflow', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final model = AgendaModel(
        FakeAgendaRepository(),
        FakeArtworkRepository(),
      );

      for (final width in [599.0, 600.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpWidget(agendaHost(model, scale: 2));
        await tester.pumpAndSettle();

        final summary = tester.getCenter(find.byType(TimingSummaryCard));
        final firstCard = tester.getCenter(find.byType(AgendaEntryCard).first);
        expect(summary.dx < firstCard.dx, width >= 600);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('delete requires confirmation before removing slot', (
      tester,
    ) async {
      final model = AgendaModel(
        FakeAgendaRepository(),
        FakeArtworkRepository(),
      );
      await tester.pumpWidget(agendaHost(model));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(model.entries, hasLength(2));

      await tester.tap(find.text('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить').last);
      await tester.pumpAndSettle();
      expect(model.entries, hasLength(1));
    });

    testWidgets(
      'SlotForm validates fields, survives keyboard, confirms discard',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 640);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        addTearDown(tester.view.reset);

        final model = AgendaModel(
          FakeAgendaRepository(),
          FakeArtworkRepository(),
        );
        await model.load();

        await tester.pumpWidget(
          formHost(model, artwork: demoArtworks.first, scale: 2),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        expect(
          tester.widget<TextFormField>(fields.at(0)).controller?.text,
          '2026-12-14',
        );
        await tester.enterText(fields.at(2), 'А');
        await tester.enterText(fields.at(3), '0');
        await tester.ensureVisible(find.text('Сохранить'));
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(find.text('Укажите имя (от 2 символов)'), findsOneWidget);
        expect(find.text('Минуты: от 1 до 180'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Выйти без сохранения?'), findsOneWidget);
        await tester.tap(find.text('Остаться'));
        await tester.pumpAndSettle();
        expect(find.text('Новый пункт'), findsOneWidget);
      },
    );
  });

  group('End-to-end ArtSeminar agenda flow', () {
    testWidgets('adds artwork to agenda and 401 returns to login', (
      tester,
    ) async {
      final accountStore = FakeAccountRepository();
      final account = AccountModel(accountStore);
      await account.restore();
      final agendaRepo = FakeAgendaRepository();

      await tester.pumpWidget(
        ArtSeminar(
          account: account,
          artworks: FakeArtworkRepository(),
          agenda: agendaRepo,
        ),
      );

      await tester.ensureVisible(find.text('Войти'));
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Water Lilies'));
      await tester.tap(find.text('Water Lilies'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Добавить в программу'));
      await tester.tap(find.text('Добавить в программу'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(2), 'Рассул');
      await tester.enterText(fields.at(3), '20');
      await tester.ensureVisible(find.text('Сохранить'));
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.text('Программа дня'), findsOneWidget);
      expect(find.text('Перерасход 10 мин'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ведущий: Рассул'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(AgendaScreen),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      expect(find.text('Ведущий: Рассул'), findsOneWidget);

      final api = ApiClient(
        MockClient((_) async => http.Response('', 401)),
        host: '10.0.2.2:3000',
        onUnauthorized: account.expire,
      );
      await expectLater(
        api.get('/slots'),
        throwsA(isA<UnauthorizedException>()),
      );
      api.close();
      await tester.pumpAndSettle();

      expect(await accountStore.hasSession(), isFalse);
      expect(find.text('Войти'), findsOneWidget);
    });
  });
}

class _DelayedAgendaRepo implements AgendaRepository {
  _DelayedAgendaRepo(this.future);

  final Future<List<AgendaSlot>> future;

  @override
  Future<List<AgendaSlot>> listSlots() => future;

  @override
  Future<AgendaSlot> getById(String id) => throw UnimplementedError();

  @override
  Future<AgendaSlot> createSlot(AgendaSlot draft) => throw UnimplementedError();

  @override
  Future<AgendaSlot> updateSlot(AgendaSlot slot) => throw UnimplementedError();

  @override
  Future<void> deleteSlot(String id) => throw UnimplementedError();
}
