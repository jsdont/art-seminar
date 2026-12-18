import 'agenda_slot.dart';

abstract interface class AgendaRepository {
  Future<List<AgendaSlot>> listSlots();
  Future<AgendaSlot> getById(String id);
  Future<AgendaSlot> createSlot(AgendaSlot draft);
  Future<AgendaSlot> updateSlot(AgendaSlot slot);
  Future<void> deleteSlot(String id);
}
