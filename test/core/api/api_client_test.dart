import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:art_seminar/core/api/api_client.dart';
import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/core/api/error_message.dart';
import 'package:art_seminar/core/storage/session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Session extends Fake implements SessionStore {
  int reads = 0;
  bool unavailable = false;

  @override
  Future<String?> readToken() async {
    reads++;
    if (unavailable) throw const FileSystemException('unavailable');
    return 'test-token';
  }
}

void main() {
  test(
    'missing production host blocks requests before reading a token',
    () async {
      final session = _Session();
      final api = ApiClient(
        MockClient((_) async => fail('must not send credentials')),
        host: '',
        store: session,
      );
      await expectLater(
        api.get('/slots'),
        throwsA(isA<MissingHostException>()),
      );
      expect(session.reads, 0);
      api.close();
    },
  );

  test(
    'session errors are retryable and local debug traffic stays on loopback',
    () async {
      final session = _Session()..unavailable = true;
      var sent = 0;
      final api = ApiClient(
        MockClient((request) async {
          sent++;
          expect(request.url.toString(), 'http://127.0.0.1:3000/slots');
          return http.Response('[]', 200);
        }),
        host: '127.0.0.1:3000',
        store: session,
      );
      await expectLater(
        api.get('/slots'),
        throwsA(isA<SessionReadException>()),
      );
      expect(sent, 0);
      session.unavailable = false;
      expect(await api.get('/slots'), isEmpty);
      expect(sent, 1);
      api.close();
    },
  );

  ApiClient clientForStatus(int status) => ApiClient(
    MockClient((_) async => http.Response('', status)),
    host: 'example.org',
  );

  test(
    'museum search uses HTTPS, encodes the query and never reads the token',
    () async {
      final session = _Session();
      final api = ApiClient(
        MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.scheme, 'https');
          expect(request.url.queryParameters['q'], 'Моне & вода');
          expect(request.headers['Authorization'], isNull);
          return http.Response.bytes(utf8.encode('{"title":"Кувшинки"}'), 200);
        }),
        host: 'api.artic.edu',
        store: session,
      );
      expect(
        await api.get('/api/v1/artworks/search', query: {'q': 'Моне & вода'}),
        {'title': 'Кувшинки'},
      );
      expect(session.reads, 0);
    },
  );

  test(
    'agenda sends JSON and a bearer token, reads the server reply',
    () async {
      final methods = <String>[];
      final api = ApiClient(
        MockClient((request) async {
          methods.add(request.method);
          expect(request.url.scheme, 'http');
          expect(request.headers['Authorization'], 'Bearer test-token');
          expect(request.followRedirects, isFalse);
          if (request.method == 'DELETE') return http.Response('', 204);
          expect(
            request.headers['Content-Type'],
            startsWith('application/json'),
          );
          expect(jsonDecode(request.body), {'speaker': 'Алина'});
          return http.Response(
            '{"id":"slot-9"}',
            request.method == 'POST' ? 201 : 200,
          );
        }),
        host: '10.0.2.2:3000',
        store: _Session(),
      );
      const body = {'speaker': 'Алина'};
      expect(await api.post('/slots', body), {'id': 'slot-9'});
      expect(await api.put('/slots/slot-9', body), {'id': 'slot-9'});
      await api.delete('/slots/slot-9');
      expect(methods, ['POST', 'PUT', 'DELETE']);
    },
  );

  test('create needs 201 and delete accepts an empty 200', () async {
    final api = ApiClient(
      MockClient((_) async => http.Response('{}', 200)),
      host: 'example.org',
    );
    await expectLater(
      api.post('/slots', {}),
      throwsA(isA<BadResponseException>()),
    );
    await clientForStatus(200).delete('/slots/1');
  });

  test('401 calls the session handler before reporting the error', () async {
    var signedIn = true;
    final api = ApiClient(
      MockClient((_) async => http.Response('', 401)),
      host: 'example.org',
      onUnauthorized: () async {
        signedIn = false;
      },
    );
    await expectLater(api.get('/slots'), throwsA(isA<UnauthorizedException>()));
    expect(signedIn, isFalse);
  });

  test('404 becomes NotFound even with an unreadable body', () async {
    await expectLater(
      clientForStatus(404).get('/slots/1'),
      throwsA(isA<NotFoundException>()),
    );
  });

  for (final status in [400, 500, 503]) {
    test('$status reaches the user as a status code', () async {
      await expectLater(
        clientForStatus(status).get('/slots'),
        throwsA(
          isA<ServerException>().having(
            errorMessage,
            'message',
            contains('$status'),
          ),
        ),
      );
    });
  }

  test('malformed JSON keeps the path out of the user message', () async {
    await expectLater(
      clientForStatus(200).get('/slots'),
      throwsA(
        isA<BadResponseException>()
            .having((error) => error.detail, 'detail', contains('/slots'))
            .having(errorMessage, 'message', isNot(contains('/slots'))),
      ),
    );
  });

  test('socket failure becomes NoConnection', () async {
    final api = ApiClient(
      MockClient((_) async => throw const SocketException('offline')),
      host: 'example.org',
    );
    await expectLater(api.get('/slots'), throwsA(isA<NoConnectionException>()));
  });

  testWidgets('an unanswered request times out after ten virtual seconds', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final api = ApiClient(
      MockClient((_) => pending.future),
      host: 'example.org',
    );
    final check = expectLater(
      api.get('/slots'),
      throwsA(isA<NoConnectionException>()),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    await check;
    pending.complete(http.Response('[]', 200));
    await tester.pump();
  });
}
