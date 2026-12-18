import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/json_field.dart';
import '../../core/storage/catalogue_file.dart';
import 'artwork.dart';
import 'artwork_repository.dart';

class HttpArtworkRepository implements ArtworkRepository {
  HttpArtworkRepository(this._api, this._file);

  final ApiClient _api;
  final CatalogueFile _file;
  static const path = '/api/v1/artworks';
  static const fields =
      'id,title,artist_display,date_display,image_id,thumbnail,is_public_domain';
  static const featured = [16568, 28560, 27992, 14655, 16571, 111628];
  int _request = 0;
  Future<void> _pendingWrite = Future.value();

  @override
  Future<SearchResult> search(String query, {bool publicOnly = false}) async {
    final number = ++_request;
    try {
      final List<Artwork> items;
      if (query.isEmpty) {
        final originals = await getByIds(featured);
        items =
            originals
                .where((item) => !publicOnly || item.isPublicDomain)
                .toList()
              ..sort(
                (a, b) =>
                    featured.indexOf(a.id).compareTo(featured.indexOf(b.id)),
              );
      } else {
        final body = await _api.get(
          '$path/search',
          query: {
            'q': query,
            'fields': fields,
            'limit': '20',
            if (publicOnly) 'query[term][is_public_domain]': 'true',
          },
        );
        items = _list(body);
      }
      if (items.isNotEmpty && number == _request) {
        final data = jsonEncode({
          'data': items,
          'query': query,
          'publicOnly': publicOnly,
        });
        // Serialize file writes so a slow old write cannot replace a newer one.
        _pendingWrite = _pendingWrite.then((_) => _save(data));
        await _pendingWrite;
      }
      return (items: items, stale: false, query: query, publicOnly: publicOnly);
    } on NoConnectionException {
      await _pendingWrite;
      final saved = await _cached();
      if (saved == null) rethrow;
      return saved;
    }
  }

  Future<void> _save(String data) async {
    try {
      await _file.write(data);
    } on Exception {
      // File system and platform failures must not hide a successful search.
      if (kDebugMode) log('Cannot write catalogue', name: 'cache');
    }
  }

  Future<SearchResult?> _cached() async {
    try {
      final data = await _file.read();
      if (data == null) return null;
      final Object? body = jsonDecode(data);
      if (body is! Map<String, dynamic>) return null;
      return (
        items: _list(body),
        stale: true,
        query: field<String>(body, 'query'),
        publicOnly: field<bool>(body, 'publicOnly'),
      );
    } on FormatException {
      if (kDebugMode) log('Invalid catalogue file', name: 'cache');
    } on BadResponseException catch (e) {
      if (kDebugMode) log('Invalid catalogue data: ${e.detail}', name: 'cache');
    } on Exception {
      if (kDebugMode) log('Cannot read catalogue', name: 'cache');
    }
    return null;
  }

  @override
  Future<Artwork> getById(int id) async {
    final body = await _api.get('$path/$id', query: {'fields': fields});
    final item = _item(_data(body));
    if (item.id != id) {
      throw const BadResponseException('artworks: unexpected id');
    }
    return item;
  }

  @override
  Future<List<Artwork>> getByIds(List<int> ids) async {
    final unique = ids.toSet().toList();
    final items = <Artwork>[];
    for (var i = 0; i < unique.length; i += 50) {
      final batch = unique.skip(i).take(50);
      final body = await _api.get(
        path,
        query: {'ids': batch.join(','), 'fields': fields, 'limit': '50'},
      );
      items.addAll(_list(body));
    }
    return items;
  }

  Object? _data(Object? body) =>
      body is Map<String, dynamic> ? body['data'] : null;

  List<Artwork> _list(Object? body) {
    final data = _data(body);
    if (data is! List) {
      throw const BadResponseException('artworks: data must be a list');
    }
    return data.map(_item).toList();
  }

  Artwork _item(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const BadResponseException('artworks: data must contain objects');
    }
    try {
      return Artwork.fromJson(value);
    } on FormatException catch (e) {
      throw BadResponseException('artworks: ${e.message}');
    }
  }
}
