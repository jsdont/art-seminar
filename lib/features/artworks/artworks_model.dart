import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import 'artwork.dart';
import 'artwork_repository.dart';

class ArtworksModel extends ChangeNotifier {
  ArtworksModel(this._repository);

  final ArtworkRepository _repository;
  bool loading = false;
  ApiException? error;
  SearchResult? result;
  String query = '';
  bool publicOnly = false;
  Timer? _timer;
  int _request = 0;

  List<Artwork> get items => result?.items ?? const [];
  bool get stale => result?.stale ?? false;
  Future<Artwork> detail(int id) => _repository.getById(id);

  void type(String value) {
    _timer?.cancel();
    query = value.trim();
    // Invalidate the previous response even during the debounce interval.
    _request++;
    loading = true;
    notifyListeners();
    _timer = Timer(const Duration(milliseconds: 350), () => unawaited(_load()));
  }

  Future<void> search(String value, {bool? publicOnly}) {
    _timer?.cancel();
    query = value.trim();
    this.publicOnly = publicOnly ?? this.publicOnly;
    return _load();
  }

  Future<void> refresh() async {
    if (!loading) await _load();
  }

  Future<void> _load() async {
    final number = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repository.search(query, publicOnly: publicOnly);
      if (number != _request) return;
      result = data;
    } on ApiException catch (e) {
      if (number != _request) return;
      result = null;
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _request++;
    _timer?.cancel();
    super.dispose();
  }
}
