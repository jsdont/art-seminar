import '../../core/api/api_exception.dart';
import 'agenda_repository.dart';
import 'agenda_slot.dart';
import 'slot_format.dart';

class FakeAgendaRepository implements AgendaRepository {
  FakeAgendaRepository({
    List<AgendaSlot>? seed,
    this.failure,
    this.delay = Duration.zero,
  }) : _items = List<AgendaSlot>.from(seed ?? defaultSeed) {
    _counter = _items.length;
  }

  static const defaultSeed = [
    AgendaSlot(
      id: 'slot-1',
      artworkId: 16568,
      seminarDate: '2026-12-14',
      position: 1,
      speaker: 'Алина',
      minutes: 15,
      format: SlotFormat.discussion,
      question: 'Где заканчивается отражение и начинается вода?',
    ),
    AgendaSlot(
      id: 'slot-2',
      artworkId: 28560,
      seminarDate: '2026-12-14',
      position: 2,
      speaker: 'Тимур',
      minutes: 20,
      format: SlotFormat.comparison,
      question: 'Как цвет передаёт настроение комнаты?',
    ),
    AgendaSlot(
      id: 'slot-3',
      artworkId: 27992,
      seminarDate: '2026-12-21',
      position: 1,
      speaker: 'Ведущий клуба',
      minutes: 15,
      format: SlotFormat.intro,
      question: 'Почему фигуры на берегу кажутся неподвижными?',
    ),
  ];

  final List<AgendaSlot> _items;
  ApiException? failure;
  final Duration delay;
  int _counter = 0;

  Future<void> _check() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final problem = failure;
    if (problem != null) throw problem;
  }

  @override
  Future<List<AgendaSlot>> listSlots() async {
    await _check();
    return List<AgendaSlot>.unmodifiable(_items);
  }

  @override
  Future<AgendaSlot> getById(String id) async {
    await _check();
    return _items.firstWhere(
      (item) => item.id == id,
      orElse: () => throw const NotFoundException(),
    );
  }

  @override
  Future<AgendaSlot> createSlot(AgendaSlot draft) async {
    await _check();
    String id;
    do {
      id = 'slot-${++_counter}';
    } while (_items.any((item) => item.id == id));
    final created = draft.copyWith(id: id);
    _items.add(created);
    return created;
  }

  @override
  Future<AgendaSlot> updateSlot(AgendaSlot slot) async {
    await _check();
    final index = _items.indexWhere((item) => item.id == slot.id);
    if (index < 0) throw const NotFoundException();
    _items[index] = slot;
    return slot;
  }

  @override
  Future<void> deleteSlot(String id) async {
    await _check();
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) throw const NotFoundException();
    _items.removeAt(index);
  }
}
