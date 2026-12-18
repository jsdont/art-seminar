import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../storage/session_store.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient(
    this._client, {
    required this.host,
    this._store,
    this.onUnauthorized,
  });

  ApiClient.connect({
    required String host,
    SessionStore? store,
    Future<void> Function()? onUnauthorized,
  }) : this(
         http.Client(),
         host: host,
         store: store,
         onUnauthorized: onUnauthorized,
       );

  final http.Client _client;
  final String host;
  final SessionStore? _store;
  final Future<void> Function()? onUnauthorized;
  static const timeout = Duration(seconds: 10);

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);

  Future<void> delete(String path) async {
    await _send('DELETE', path);
  }

  void close() => _client.close();

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    if (host.isEmpty) throw const MissingHostException();
    const localHosts = {'10.0.2.2:3000', '127.0.0.1:3000', 'localhost:3000'};
    final uri = kDebugMode && localHosts.contains(host)
        ? Uri.http(host, path, query)
        : Uri.https(host, path, query);
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final domain = uri.host.replaceFirst(RegExp(r'\.$'), '');
    if (domain != 'artic.edu' && !domain.endsWith('.artic.edu')) {
      final String? token;
      try {
        token = await _store?.readToken();
      } on Exception {
        throw const SessionReadException();
      }
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
        request.followRedirects = false;
      }
    }

    final time = Stopwatch()..start();
    http.Response? response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on SocketException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } finally {
      if (kDebugMode) {
        final status = response?.statusCode ?? 'offline';
        log(
          '$method ${uri.path} $status ${time.elapsedMilliseconds}ms',
          name: 'api',
        );
      }
    }
    if (response.statusCode == 401) await onUnauthorized?.call();
    _check(method, response.statusCode);
    if (method == 'DELETE') return null;
    return _decode(response, path);
  }

  void _check(String method, int status) {
    if (status == 401) throw const UnauthorizedException();
    if (status == 404) throw const NotFoundException();
    if (status >= 400) throw ServerException(status);
    if (method == 'DELETE' && status == 204) return;
    final expected = method == 'POST' ? 201 : 200;
    if (status != expected) {
      throw BadResponseException('$method: unexpected status $status');
    }
  }

  dynamic _decode(http.Response response, String path) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw BadResponseException('$path: invalid JSON body');
    }
  }
}
