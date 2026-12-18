import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'agenda_repository.dart';
import 'agenda_slot.dart';

class HttpAgendaRepository implements AgendaRepository {
  HttpAgendaRepository(this._api, {this.path = '/slots'});

  final ApiClient _api;
  final String path;

  String _itemPath(String id) {
    // ApiClient encodes the path. IDs must stay within a single segment.
    if (id.isEmpty ||
        id == '.' ||
        id == '..' ||
        id.contains(RegExp(r'[/\\]'))) {
      throw const BadResponseException('agenda: invalid id');
    }
    return '$path/$id';
  }

  @override
  Future<List<AgendaSlot>> listSlots() async {
    final body = await _api.get(path);
    if (body is! List) {
      throw const BadResponseException('agenda: slots must be a list');
    }
    return body.map(_slot).toList();
  }

  @override
  Future<AgendaSlot> getById(String id) async {
    final result = _slot(await _api.get(_itemPath(id)));
    if (result.id != id) {
      throw const BadResponseException('agenda: unexpected id');
    }
    return result;
  }

  @override
  Future<AgendaSlot> createSlot(AgendaSlot draft) async {
    final body = await _api.post(path, draft.toJson(includeId: false));
    return _slot(body);
  }

  @override
  Future<AgendaSlot> updateSlot(AgendaSlot slot) async {
    final body = await _api.put(_itemPath(slot.id), slot.toJson());
    final updated = _slot(body);
    if (updated.id != slot.id) {
      throw const BadResponseException('agenda: unexpected id');
    }
    return updated;
  }

  @override
  Future<void> deleteSlot(String id) => _api.delete(_itemPath(id));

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
