import 'dart:async';
import 'dart:io';

import 'package:art_seminar/core/api/api_client.dart';
import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/core/storage/catalogue_file.dart';
import 'package:art_seminar/features/artworks/artwork.dart';
import 'package:art_seminar/features/artworks/artworks_model.dart';
import 'package:art_seminar/features/artworks/catalogue_screen.dart';
import 'package:art_seminar/features/artworks/detail_screen.dart';
import 'package:art_seminar/features/artworks/fake_artwork_repository.dart';
import 'package:art_seminar/features/artworks/http_artwork_repository.dart';
import 'package:art_seminar/features/artworks/thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _MemoryFile implements CatalogueFile {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String text) async {
    data = text;
  }
}

HttpArtworkRepository repository(MockClient client, [CatalogueFile? file]) =>
    HttpArtworkRepository(
      ApiClient(client, host: 'api.artic.edu'),
      file ?? _MemoryFile(),
    );

Widget catalogue(ArtworksModel model, {double scale = 1}) =>
    ChangeNotifierProvider.value(
      value: model,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child ?? const SizedBox(),
        ),
        home: const Scaffold(body: CatalogueScreen(defaultFilter: 'all')),
      ),
    );

void main() {
  test('nested thumbnail, numeric id and optional fields round-trip', () {
    final item = Artwork.fromJson({
      'id': 1.0,
      'title': 'Pond',
      'thumbnail': {'width': 12.0, 'alt_text': 'Lilies'},
    });
    expect(item.thumbnail?.width, 12);
    expect(item.imageId, isNull);
    expect(Artwork.fromJson(item.toJson()).toJson(), item.toJson());
    expect(item.copyWith(title: 'Lake').title, 'Lake');
    expect(item.title, 'Pond');
    expect(item.museumLink.toString(), 'https://www.artic.edu/artworks/1');
  });

  test('bad id and thumbnail type identify their fields', () {
    expect(
      () => Artwork.fromJson({'id': '1', 'title': 'a'}),
      throwsFormatException,
    );
    expect(() => Thumbnail.fromJson({'height': 'wide'}), throwsFormatException);
  });

  test('bad nested response names the resource and field', () async {
    final repo = repository(
      MockClient(
        (_) async => http.Response(
          '{"data":{"id":1,"title":"A","thumbnail":{"width":true}}}',
          200,
        ),
      ),
    );
    await expectLater(
      repo.getById(1),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.detail,
          'field',
          contains('artworks: width'),
        ),
      ),
    );
  });

  test('search sends the API query and public-domain filter', () async {
    final repo = repository(
      MockClient((request) async {
        expect(request.url.path, '/api/v1/artworks/search');
        expect(request.url.queryParameters['q'], 'van Gogh');
        expect(
          request.url.queryParameters['query[term][is_public_domain]'],
          'true',
        );
        return http.Response('{"data":[]}', 200);
      }),
    );
    expect((await repo.search('van Gogh', publicOnly: true)).items, isEmpty);
  });

  test('lookup by ID does not depend on the last search', () async {
    final repo = repository(
      MockClient((request) async {
        expect(request.url.path, '/api/v1/artworks');
        expect(request.url.queryParameters['ids'], '1,2');
        return http.Response('{"data":[{"id":2,"title":"B"}]}', 200);
      }),
    );
    expect((await repo.getByIds([1, 1, 2])).single.id, 2);
  });

  test(
    'cache only substitutes for no connection and survives a restart',
    () async {
      var status = 200;
      final file = _MemoryFile();
      final client = MockClient((_) async {
        if (status == 0) throw const SocketException('offline');
        return http.Response('{"data":[{"id":1,"title":"A"}]}', status);
      });
      await repository(client, file).search('first');
      final model = ArtworksModel(repository(client, file));
      status = 0;
      await model.search('second');
      expect(model.items.single.id, 1);
      expect(model.stale, isTrue);
      expect(model.result?.query, 'first');
      status = 503;
      await model.refresh();
      expect(model.error, isA<ServerException>());
      status = 200;
      await model.refresh();
      expect(model.stale, isFalse);
      expect(model.result?.query, 'second');
    },
  );

  test('missing or corrupt file leaves a visible connection error', () async {
    final file = _MemoryFile();
    final repo = repository(
      MockClient((_) async => throw const SocketException('offline')),
      file,
    );
    final model = ArtworksModel(repo);
    for (final data in [null, 'broken']) {
      file.data = data;
      await model.search('a');
      expect(model.error, isA<NoConnectionException>());
      expect(model.items, isEmpty);
    }
  });

  test('a late response cannot overwrite newer results or cache', () async {
    final pending = Completer<http.Response>();
    final file = _MemoryFile();
    final repo = repository(
      MockClient((request) async {
        if (request.url.queryParameters['q'] == 'first') return pending.future;
        return http.Response('{"data":[{"id":2,"title":"B"}]}', 200);
      }),
      file,
    );
    final model = ArtworksModel(repo);
    final first = model.search('first');
    await model.search('second');
    pending.complete(http.Response('{"data":[{"id":1,"title":"A"}]}', 200));
    await first;
    expect(model.items.single.id, 2);
    expect(file.data, contains('second'));
  });

  test(
    'demo search and filter cover an empty result and missing image',
    () async {
      final model = ArtworksModel(FakeArtworkRepository());
      await model.search('hopper');
      expect(model.items.single.imageId, isNull);
      await model.search('hopper', publicOnly: true);
      expect(model.items, isEmpty);
    },
  );

  testWidgets('debounce sends only the latest input after 350ms', (
    tester,
  ) async {
    final queries = <String?>[];
    final model = ArtworksModel(
      repository(
        MockClient((request) async {
          queries.add(request.url.queryParameters['q']);
          return http.Response('{"data":[]}', 200);
        }),
      ),
    );
    model.type('M');
    await tester.pump(const Duration(milliseconds: 200));
    model.type('Monet');
    await tester.pump(const Duration(milliseconds: 349));
    expect(queries, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(queries, ['Monet']);
    model.dispose();
  });

  testWidgets('503 shows status and retry restores the list', (tester) async {
    final repo = FakeArtworkRepository(failure: const ServerException(503));
    await tester.pumpWidget(catalogue(ArtworksModel(repo)));
    await tester.pumpAndSettle();
    expect(find.textContaining('503'), findsOneWidget);
    repo.failure = null;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Water Lilies'), findsOneWidget);
    expect(find.text('Показано 6'), findsOneWidget);
  });

  testWidgets('list becomes a grid at exactly 600 with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(599, 900);
    await tester.pumpWidget(
      catalogue(ArtworksModel(FakeArtworkRepository()), scale: 2),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SliverList), findsOneWidget);
    tester.view.physicalSize = const Size(600, 900);
    await tester.pumpAndSettle();
    expect(find.byType(SliverGrid), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gone artwork leads back to the list', (tester) async {
    final repo = FakeArtworkRepository();
    await tester.pumpWidget(catalogue(ArtworksModel(repo)));
    await tester.pumpAndSettle();
    repo.failure = const NotFoundException();
    await tester.tap(find.text('Water Lilies'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Water Lilies'), findsOneWidget);
  });

  testWidgets('leaving detail during loading ignores the late response', (
    tester,
  ) async {
    const item = Artwork(id: 1, title: 'Test');
    final pending = Completer<Artwork>();
    await tester.pumpWidget(
      MaterialApp(
        home: DetailScreen(artwork: item, load: (_) => pending.future),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    pending.complete(item);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
