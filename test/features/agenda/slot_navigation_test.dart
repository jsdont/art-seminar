import 'dart:async';

import 'package:art_seminar/core/api/api_exception.dart';
import 'package:art_seminar/features/account/account_model.dart';
import 'package:art_seminar/features/account/fake_account_repository.dart';
import 'package:art_seminar/features/agenda/agenda_model.dart';
import 'package:art_seminar/features/agenda/agenda_slot.dart';
import 'package:art_seminar/features/agenda/fake_agenda_repository.dart';
import 'package:art_seminar/features/agenda/slot_form_screen.dart';
import 'package:art_seminar/features/artworks/demo_artworks.dart';
import 'package:art_seminar/features/artworks/fake_artwork_repository.dart';
import 'package:art_seminar/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _SlowSave extends FakeAgendaRepository {
  final reply = Completer<AgendaSlot>();

  @override
  Future<AgendaSlot> updateSlot(AgendaSlot slot) => reply.future;
}

class _SlowLoad extends FakeAgendaRepository {
  var reply = Completer<List<AgendaSlot>>();

  @override
  Future<List<AgendaSlot>> listSlots() => reply.future;
}

void main() {
  test(
    'agenda JSON accepts leap days and rejects normalized or malformed dates',
    () {
      final data = FakeAgendaRepository.defaultSeed.first.toJson();
      for (final date in [
        '2025-02-29',
        '2026-02-31',
        '2026-13-01',
        '0000-01-01',
      ]) {
        expect(
          () => AgendaSlot.fromJson({...data, 'seminarDate': date}),
          throwsFormatException,
        );
      }
      expect(
        AgendaSlot.fromJson({...data, 'seminarDate': '2024-02-29'}).seminarDate,
        '2024-02-29',
      );
    },
  );

  testWidgets(
    'readonly picker opens an existing date outside the default range',
    (tester) async {
      final initial = FakeAgendaRepository.defaultSeed.first.copyWith(
        seminarDate: '2035-05-20',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SlotFormScreen(
            editing: initial,
            initialDate: initial.seminarDate,
            initialPosition: 1,
          ),
        ),
      );
      final field = find.byType(TextFormField).first;
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: field, matching: find.byType(EditableText)),
            )
            .readOnly,
        isTrue,
      );
      await tester.tap(field);
      await tester.pumpAndSettle();
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.initialDate, DateTime(2035, 5, 20));
      expect(picker.lastDate, DateTime(2035, 5, 20));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('back cannot interrupt a save; caller receives the server slot', (
    tester,
  ) async {
    final repo = _SlowSave();
    final model = AgendaModel(repo, FakeArtworkRepository());
    await model.load();
    final original = FakeAgendaRepository.defaultSeed.first;
    AgendaSlot? result;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<AgendaSlot>(
                    MaterialPageRoute(
                      builder: (_) => SlotFormScreen(
                        editing: original,
                        initialDate: original.seminarDate,
                        initialPosition: original.position,
                      ),
                    ),
                  );
                },
                child: const Text('Редактировать'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Редактировать'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Правка пункта'), findsOneWidget);
    expect(find.text('Выйти без сохранения?'), findsNothing);
    final serverReply = original.copyWith(speaker: 'Ответ сервера');
    repo.reply.complete(serverReply);
    await tester.pumpAndSettle();
    expect(find.text('Редактировать'), findsOneWidget);
    expect(result, same(serverReply));
  });

  testWidgets(
    'add waits for the initial agenda before proposing a day and position',
    (tester) async {
      final agenda = _SlowLoad();
      final account = AccountModel(FakeAccountRepository());
      await account.signIn('guide@example.org', 'gallery');
      await tester.pumpWidget(
        ArtSeminar(
          account: account,
          agenda: agenda,
          artworks: FakeArtworkRepository(),
        ),
      );
      // A hidden tab contains an animated loader, so advance the finite transitions explicitly.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final art = find.text(demoArtworks.first.title);
      await tester.ensureVisible(art);
      await tester.tap(art);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final add = find.text('Добавить в программу');
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SlotFormScreen), findsNothing);
      agenda.reply.completeError(const ServerException(503));
      await tester.pumpAndSettle();
      expect(find.textContaining('503'), findsOneWidget);
      agenda.reply = Completer<List<AgendaSlot>>();
      await tester.tap(find.text('Повторить'));
      await tester.pump();
      agenda.reply.complete([
        FakeAgendaRepository.defaultSeed.first.copyWith(
          seminarDate: '2028-04-20',
          position: 7,
        ),
      ]);
      await tester.pumpAndSettle();
      final form = tester.widget<SlotFormScreen>(find.byType(SlotFormScreen));
      expect(form.initialPosition, 8);
      expect(form.initialDate, '2028-04-20');
    },
  );
}
