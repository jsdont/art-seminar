import 'dart:async';

import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/features/agenda/agenda_model.dart';
import 'package:art_seminar/features/agenda/agenda_slot.dart';
import 'package:art_seminar/features/agenda/fake_agenda_repository.dart';
import 'package:art_seminar/features/artworks/fake_artwork_repository.dart';
import 'package:art_seminar/features/artworks/artwork.dart';
import 'package:flutter_test/flutter_test.dart';

class _SlowRefresh extends FakeAgendaRepository {
  final reply = Completer<List<AgendaSlot>>();
  int reads = 0;
  @override
  Future<List<AgendaSlot>> listSlots() {
    if (++reads == 2) return reply.future;
    return super.listSlots();
  }
}

class _FailedSwap extends FakeAgendaRepository {
  int writes = 0;
  @override
  Future<AgendaSlot> updateSlot(AgendaSlot slot) {
    if (++writes == 2) throw const ServerException(503);
    return super.updateSlot(slot);
  }
}

class _ChangingMuseum extends FakeArtworkRepository {
  bool removed = false;
  @override
  Future<List<Artwork>> getByIds(List<int> ids) async =>
      removed ? [] : super.getByIds(ids);
}

void main() {
  test(
    'read an individual slot, including missing and freshly generated ids',
    () async {
      final seed = FakeAgendaRepository.defaultSeed.last;
      final repo = FakeAgendaRepository(seed: [seed.copyWith(id: 'slot-2')]);
      expect((await repo.getById('slot-2')).speaker, seed.speaker);
      final created = await repo.createSlot(
        seed.copyWith(id: '', speaker: 'Вера'),
      );
      expect(created.id, isNot('slot-2'));
      expect((await repo.getById(created.id)).speaker, 'Вера');
      await repo.deleteSlot(created.id);
      await expectLater(
        repo.getById(created.id),
        throwsA(isA<NotFoundException>()),
      );
    },
  );

  test('reject impossible February date', () {
    final json = FakeAgendaRepository.defaultSeed.first.toJson();
    json['seminarDate'] = '2026-02-31';
    expect(() => AgendaSlot.fromJson(json), throwsFormatException);
  });
  test('an old GET cannot undo a successful deletion on screen', () async {
    final repo = _SlowRefresh();
    final model = AgendaModel(repo, FakeArtworkRepository());
    await model.load();
    final refresh = model.load();
    final deletion = model.deleteSlot('slot-1');
    await Future<void>.delayed(Duration.zero);
    repo.reply.complete(FakeAgendaRepository.defaultSeed);
    await refresh;
    expect(await deletion, isTrue);
    expect(model.entries.map((e) => e.slot.id), ['slot-2']);
  });
  test('failed second PUT does not leave duplicate positions', () async {
    final repo = _FailedSwap();
    final model = AgendaModel(repo, FakeArtworkRepository());
    await model.load();
    expect(await model.moveSlot('slot-2', -1), isFalse);
    final day = (await repo.listSlots()).where(
      (s) => s.seminarDate == model.selectedDate,
    );
    expect(day.map((s) => s.position), [1, 2]);
  });
  test('museum removal clears old art after a successful refresh', () async {
    final museum = _ChangingMuseum();
    final model = AgendaModel(FakeAgendaRepository(), museum);
    await model.load();
    expect(model.entries.first.artworkMissing, isFalse);
    museum.removed = true;
    await model.load();
    expect(model.entries.first.artworkMissing, isTrue);
  });
}
