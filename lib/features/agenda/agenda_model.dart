import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../artworks/artwork.dart';
import '../artworks/artwork_repository.dart';
import 'agenda_entry.dart';
import 'agenda_repository.dart';
import 'agenda_slot.dart';

class AgendaModel extends ChangeNotifier {
  AgendaModel(this._agenda, this._artworks, {String initialDate = '2026-12-14'})
    : _selectedDate = initialDate;

  final AgendaRepository _agenda;
  final ArtworkRepository _artworks;

  List<AgendaSlot> _slots = const [];
  final Map<int, Artwork> _artworkMap = {};
  String _selectedDate;
  int _pendingReads = 0;
  Future<void>? _sharedRead;
  bool _loaded = false;
  bool _busy = false;
  bool _disposed = false;
  bool _artworksUnavailable = false;
  ApiException? _error;
  ApiException? _actionError;
  AgendaSlot? _lastSavedSlot;
  Future<void> _tail = Future.value();

  AgendaSlot? get lastSavedSlot => _lastSavedSlot;

  bool get loading => _pendingReads > 0;
  bool get loaded => _loaded;
  bool get busy => _busy;
  bool get artworksUnavailable => _artworksUnavailable;
  ApiException? get error => _error;
  ApiException? get actionError => _actionError;
  String get selectedDate => _selectedDate;

  List<String> get dates {
    final set = <String>{_selectedDate};
    for (final slot in _slots) {
      set.add(slot.seminarDate);
    }
    final sorted = set.toList()..sort();
    return sorted;
  }

  List<AgendaEntry> get entries {
    final daySlots =
        _slots.where((slot) => slot.seminarDate == _selectedDate).toList()
          ..sort((a, b) {
            final byPos = a.position.compareTo(b.position);
            return byPos != 0 ? byPos : a.id.compareTo(b.id);
          });
    return daySlots
        .map(
          (slot) =>
              AgendaEntry(slot: slot, artwork: _artworkMap[slot.artworkId]),
        )
        .toList();
  }

  AgendaTiming get timing {
    var sum = 0;
    for (final entry in entries) {
      sum += entry.slot.minutes;
    }
    return AgendaTiming(sum);
  }

  int get totalMinutes => timing.totalMinutes;
  int get remainingMinutes => timing.remainingMinutes;
  int get overtimeMinutes => timing.overtimeMinutes;

  int nextPositionFor(String date) {
    var maxPos = 0;
    for (final slot in _slots) {
      if (slot.seminarDate == date && slot.position > maxPos) {
        maxPos = slot.position;
      }
    }
    return maxPos + 1;
  }

  void selectDate(String date) {
    if (_selectedDate == date) return;
    _selectedDate = date;
    _actionError = null;
    _notify();
  }

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    _notify();
  }

  // A refresh and a write share the same slot list. Apply their responses in
  // the order the user requested them, including refreshes during a write.
  Future<T> _inOrder<T>(Future<T> Function() action) async {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    await previous;
    try {
      return await action();
    } finally {
      done.complete();
    }
  }

  Future<void> load() {
    final pending = _sharedRead;
    if (pending != null) return pending;
    if (_disposed) return Future.value();
    _pendingReads++;
    late final Future<void> read;
    read = _inOrder(() async {
      try {
        if (_disposed) return;
        _error = null;
        _actionError = null;
        await _readSlots();
      } on ApiException catch (error) {
        _error = error;
      } finally {
        _pendingReads--;
        if (identical(_sharedRead, read)) _sharedRead = null;
        _notify();
      }
    });
    _sharedRead = read;
    _notify();
    return read;
  }

  Future<void> _readSlots() async {
    final fetched = await _agenda.listSlots();
    if (_disposed) return;
    _slots = List.of(fetched);
    if (!_loaded &&
        _slots.isNotEmpty &&
        !_slots.any((s) => s.seminarDate == _selectedDate)) {
      _selectedDate = (_slots.map((s) => s.seminarDate).toList()..sort()).first;
    }
    _loaded = true;
    _error = null;
    final ids = _slots.map((slot) => slot.artworkId).toSet();
    await _syncArtworks(ids, replaceAll: true);
  }

  Future<void> _syncArtworks(Set<int> ids, {required bool replaceAll}) async {
    try {
      final items = ids.isEmpty
          ? <Artwork>[]
          : await _artworks.getByIds(ids.toList());
      if (_disposed) return;
      if (replaceAll) _artworkMap.clear();
      for (final art in items) {
        _artworkMap[art.id] = art;
      }
      if (replaceAll) _artworksUnavailable = false;
    } on UnauthorizedException {
      rethrow;
    } on ApiException {
      if (_disposed) return;
      _artworksUnavailable = true;
      if (replaceAll) _artworkMap.clear();
    }
  }

  Future<bool> createSlot(AgendaSlot draft) =>
      _mutate(() => _acceptSaved(_agenda.createSlot(draft)));

  Future<bool> updateSlot(AgendaSlot slot) =>
      _mutate(() => _acceptSaved(_agenda.updateSlot(slot)));

  Future<void> _acceptSaved(Future<AgendaSlot> response) async {
    final saved = await response;
    if (_disposed) return;
    _slots = [..._slots.where((s) => s.id != saved.id), saved];
    _selectedDate = saved.seminarDate;
    if (!_artworkMap.containsKey(saved.artworkId)) {
      await _syncArtworks({saved.artworkId}, replaceAll: false);
    }
    _lastSavedSlot = saved;
  }

  Future<bool> deleteSlot(String id) => _mutate(() async {
    await _agenda.deleteSlot(id);
    if (!_disposed) _slots = _slots.where((item) => item.id != id).toList();
  });

  Future<bool> moveSlot(String id, int delta) {
    final selected = _selectedDate;
    return _mutate(() async {
      if (selected != _selectedDate) throw const NotFoundException();
      final day = entries.map((entry) => entry.slot).toList();
      final index = day.indexWhere((slot) => slot.id == id);
      final target = index + delta;
      if (index < 0 || target < 0 || target >= day.length) {
        throw const NotFoundException();
      }
      day.insert(target, day.removeAt(index));
      final attempted = <AgendaSlot>[];
      final positions = <String, int>{};
      final savedSlots = <String, AgendaSlot>{};
      try {
        for (var i = 0; i < day.length; i++) {
          final slot = day[i];
          final position = i + 1;
          if (slot.position == position) continue;
          // A timed-out PUT may already have changed the server.
          attempted.add(slot);
          positions[slot.id] = position;
          final saved = await _agenda.updateSlot(
            slot.copyWith(position: position),
          );
          if (_disposed) return;
          savedSlots[saved.id] = saved;
        }
      } on ApiException catch (error) {
        if (error is! UnauthorizedException) {
          try {
            await _restoreOrder(attempted, positions);
          } on ApiException {
            // _mutate re-reads the server even if compensation is unavailable.
          }
        }
        rethrow;
      }
      if (!_disposed) {
        _slots = [for (final slot in _slots) savedSlots[slot.id] ?? slot];
      }
    });
  }

  Future<void> _restoreOrder(
    List<AgendaSlot> attempted,
    Map<String, int> positions,
  ) async {
    if (_disposed) return;
    // Read back timed-out writes. Preserve edits to other fields and only
    // undo a position that still matches the one we attempted to write.
    final current = {
      for (final slot in await _agenda.listSlots()) slot.id: slot,
    };
    for (final original in attempted.reversed) {
      if (_disposed) return;
      final slot = current[original.id];
      if (slot == null ||
          slot.seminarDate != original.seminarDate ||
          slot.position != positions[slot.id]) {
        continue;
      }
      try {
        await _agenda.updateSlot(slot.copyWith(position: original.position));
      } on NotFoundException {
        // A second user deleted it after the read. Continue restoring the rest.
        continue;
      }
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (_busy || _disposed) return false;
    _busy = true;
    // A read requested after this write must run after it completes.
    _sharedRead = null;
    _lastSavedSlot = null;
    _actionError = null;
    _notify();
    try {
      return await _inOrder(() async {
        if (_disposed) return false;
        // After a failed first load the user can still reach the form from a
        // painting. Obtain a complete snapshot before applying a change.
        if (!_loaded || _error != null) {
          try {
            await _readSlots();
          } on ApiException catch (error) {
            _error = error;
            _actionError = error;
            return false;
          }
        }
        if (_disposed) return false;
        try {
          await action();
          return !_disposed;
        } on ApiException catch (error) {
          _actionError = error;
          if (!_disposed && error is! UnauthorizedException) {
            try {
              await _readSlots();
            } on ApiException catch (readError) {
              // Until a fresh read succeeds the offline/error screen owns the list.
              _error = readError;
            }
          }
          return false;
        }
      });
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
