import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'agenda_repository.dart';
import 'agenda_slot.dart';

class HttpAgendaRepository implements AgendaRepository {
  HttpAgendaRepository(this._api, {this.path = '/slots'});

  final ApiClient _api;
  final String path;

  @override
  Future<List<AgendaSlot>> listSlots() async {
    final body = await _api.get(path);
    if (body is! List) {
      throw const BadResponseException('agenda: slots must be a list');
    }
    return body.map(_slot).toList();
  }

  @override
  Future<AgendaSlot> createSlot(AgendaSlot draft) async {
    final body = await _api.post(path, draft.toJson(includeId: false));
    return _slot(body);
  }

  @override
  Future<AgendaSlot> updateSlot(AgendaSlot slot) async {
    final body = await _api.put('$path/${slot.id}', slot.toJson());
    return _slot(body);
  }

  @override
  Future<void> deleteSlot(String id) => _api.delete('$path/$id');

  AgendaSlot _slot(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const BadResponseException('agenda: slot must be an object');
    }
    try {
      return AgendaSlot.fromJson(value);
    } on FormatException catch (e) {
      throw BadResponseException('agenda: ${e.message}');
    }
  }
}
