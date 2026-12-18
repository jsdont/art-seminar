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
  bool _loading = false;
  bool _loaded = false;
  bool _busy = false;
  bool _disposed = false;
  bool _artworksUnavailable = false;
  ApiException? _error;
  ApiException? _actionError;
  int _request = 0;

  bool get loading => _loading;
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

  Future<void> load() async {
    final number = ++_request;
    _loading = true;
    _error = null;
    _actionError = null;
    _notify();

    try {
      final fetched = await _agenda.listSlots();
      if (number != _request || _disposed) return;
      _slots = List<AgendaSlot>.from(fetched);
      if (!_slots.any((s) => s.seminarDate == _selectedDate) &&
          _slots.isNotEmpty) {
        final sortedDates = _slots.map((s) => s.seminarDate).toSet().toList()
          ..sort();
        _selectedDate = sortedDates.first;
      }
      _loaded = true;
      await _syncArtworks(_slots, number);
    } on ApiException catch (e) {
      if (number != _request || _disposed) return;
      _error = e;
    } finally {
      if (number == _request && !_disposed) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<void> _syncArtworks(List<AgendaSlot> slots, int number) async {
    final ids = slots.map((s) => s.artworkId).toSet().toList();
    if (ids.isEmpty) {
      _artworksUnavailable = false;
      return;
    }
    try {
      final items = await _artworks.getByIds(ids);
      if (number != _request || _disposed) return;
      for (final art in items) {
        _artworkMap[art.id] = art;
      }
      _artworksUnavailable = false;
    } on UnauthorizedException catch (e) {
      if (number != _request || _disposed) return;
      _error = e;
    } on ApiException {
      if (number != _request || _disposed) return;
      _artworksUnavailable = true;
    }
  }

  Future<bool> createSlot(AgendaSlot draft) => _mutate(() async {
    final saved = await _agenda.createSlot(draft);
    if (_disposed) return;
    _slots = [..._slots, saved];
    _selectedDate = saved.seminarDate;
    await _ensureArtwork(saved.artworkId);
  });

  Future<bool> updateSlot(AgendaSlot slot) => _mutate(() async {
    final saved = await _agenda.updateSlot(slot);
    if (_disposed) return;
    _slots = [
      for (final item in _slots)
        if (item.id == saved.id) saved else item,
    ];
    _selectedDate = saved.seminarDate;
    await _ensureArtwork(saved.artworkId);
  });

  Future<bool> deleteSlot(String id) => _mutate(() async {
    await _agenda.deleteSlot(id);
    if (_disposed) return;
    _slots = _slots.where((item) => item.id != id).toList();
  });

  Future<bool> moveSlot(String id, int delta) {
    final dayEntries = entries;
    final index = dayEntries.indexWhere((entry) => entry.slot.id == id);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= dayEntries.length) {
      return Future.value(false);
    }
    return _mutate(() async {
      final reordered = [for (final entry in dayEntries) entry.slot];
      final moved = reordered.removeAt(index);
      reordered.insert(target, moved);
      final updates = <AgendaSlot>[];
      for (var i = 0; i < reordered.length; i++) {
        final desired = i + 1;
        if (reordered[i].position != desired) {
          updates.add(reordered[i].copyWith(position: desired));
        }
      }
      for (final slot in updates) {
        final saved = await _agenda.updateSlot(slot);
        if (_disposed) return;
        _slots = [
          for (final item in _slots)
            if (item.id == saved.id) saved else item,
        ];
      }
    });
  }

  Future<void> _ensureArtwork(int artworkId) async {
    if (_artworkMap.containsKey(artworkId)) return;
    try {
      final items = await _artworks.getByIds([artworkId]);
      if (_disposed) return;
      for (final art in items) {
        _artworkMap[art.id] = art;
      }
    } on ApiException {
      // Missing museum details keep the slot intact with an unavailability note.
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (_busy || _disposed) return false;
    _busy = true;
    _actionError = null;
    _notify();
    try {
      await action();
      return true;
    } on ApiException catch (e) {
      if (!_disposed) _actionError = e;
      return false;
    } finally {
      if (!_disposed) {
        _busy = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    super.dispose();
  }
}
