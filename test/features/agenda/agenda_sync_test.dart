import 'dart:async';

import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/features/agenda/agenda_model.dart';
import 'package:art_seminar/features/agenda/agenda_slot.dart';
import 'package:art_seminar/features/agenda/fake_agenda_repository.dart';
import 'package:art_seminar/features/artworks/fake_artwork_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _DelayedCreate extends FakeAgendaRepository {
  final started = Completer<void>();
  final reply = Completer<void>();
  final calls = <String>[];
  AgendaSlot? returned;

  @override
  Future<List<AgendaSlot>> listSlots() {
    calls.add('list');
    return super.listSlots();
  }

  @override
  Future<AgendaSlot> createSlot(AgendaSlot draft) async {
    calls.add('create');
    started.complete();
    await reply.future;
    final saved = await super.createSlot(draft.copyWith(minutes: 21));
    returned = saved;
    return saved;
  }
}

class _LostReply extends FakeAgendaRepository {
  var writes = 0;
  @override
  Future<AgendaSlot> updateSlot(AgendaSlot slot) async {
    final committed = await super.updateSlot(slot);
    if (++writes == 2) throw const NoConnectionException();
    return committed;
  }
}

void main() {
  test('refresh requested during a POST reads after the write; repeated pulls share it', () async {
    final repository = _DelayedCreate();
    final model = AgendaModel(repository, FakeArtworkRepository());
    await model.load();
    final draft = FakeAgendaRepository.defaultSeed.first.copyWith(id: '');
    final save = model.createSlot(draft);
    await repository.started.future;
    final refresh = model.load();
    final secondRefresh = model.load();
    expect(repository.calls, ['list', 'create']);
    repository.reply.complete();
    expect(await save, isTrue);
    await Future.wait([refresh, secondRefresh]);
    expect(repository.calls, ['list', 'create', 'list']);
    expect(model.lastSavedSlot, same(repository.returned));
    expect(model.entries.map((e) => e.slot.id), contains('slot-4'));
  });

  test(
    'retrying after an initial GET failure recovers the full day before create',
    () async {
      final repository = FakeAgendaRepository(
        failure: const NoConnectionException(),
      );
      final model = AgendaModel(repository, FakeArtworkRepository());
      await model.load();
      expect(model.error, isA<NoConnectionException>());
      final draft = FakeAgendaRepository.defaultSeed.first.copyWith(id: '');
      expect(await model.createSlot(draft), isFalse);
      expect(model.lastSavedSlot, isNull);

      repository.failure = null;
      expect(await model.createSlot(draft), isTrue);
      expect(model.error, isNull);
      expect(model.loaded, isTrue);
      expect(model.entries, hasLength(3));
      expect(model.lastSavedSlot?.id, 'slot-4');
    },
  );

  test(
    'a timeout after the second PUT was committed restores both positions',
    () async {
      final repository = _LostReply();
      final model = AgendaModel(repository, FakeArtworkRepository());
      await model.load();
      expect(await model.moveSlot('slot-2', -1), isFalse);
      final day = (await repository.listSlots()).where(
        (s) => s.seminarDate == model.selectedDate,
      );
      expect(day.map((s) => s.position), [1, 2]);
      expect(model.entries.map((entry) => entry.slot.id), ['slot-1', 'slot-2']);
      expect(model.actionError, isA<NoConnectionException>());
    },
  );

  test(
    'refresh keeps the chosen empty date after deleting the last slot',
    () async {
      final model = AgendaModel(
        FakeAgendaRepository(),
        FakeArtworkRepository(),
      );
      await model.load();
      model.selectDate('2026-12-21');
      expect(await model.deleteSlot('slot-3'), isTrue);
      await model.load();
      expect(model.selectedDate, '2026-12-21');
      expect(model.entries, isEmpty);
    },
  );
}
