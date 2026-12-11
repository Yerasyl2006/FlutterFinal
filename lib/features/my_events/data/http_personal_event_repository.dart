import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/env.dart';
import '../../../core/storage/live_media.dart';
import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';
import '../domain/event_rules.dart';
import '../domain/personal_event_repository.dart';

class HttpPersonalEventRepository implements PersonalEventRepository {
  HttpPersonalEventRepository(this.api);
  final ApiClient api;
  String get _path => '${Env.backendPath}/events';
  Event _parse(dynamic json) {
    try {
      return Event.fromJson(json as Map<String, dynamic>);
    } on TypeError catch (error) {
      throw BadResponseException('PersonalEvent field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('PersonalEvent date: $error');
    }
  }

  @override
  Future<List<Event>> getAll(String userId) async {
    final json = await api.send('GET', _path, query: {'ownerId': userId});
    if (json is! List) {
      throw const BadResponseException('PersonalEvent list: expected array.');
    }
    return List.unmodifiable(json.map(_parse));
  }

  @override
  Future<Event> getById(String id) async =>
      _parse(await api.send('GET', '$_path/$id'));
  @override
  Future<Event> create(Event event, AppUser user) async {
    EventRules.authorize(event, user);
    final body = event.toJson();
    body['cover'] = await LiveMedia.upload(api, event.cover);
    return _parse(await api.send('POST', _path, body: body));
  }

  @override
  Future<Event> update(Event event, AppUser user) async {
    EventRules.authorize(event, user);
    final body = event.toJson();
    body['cover'] = await LiveMedia.upload(api, event.cover);
    return _parse(await api.send('PUT', '$_path/${event.id}', body: body));
  }

  @override
  Future<void> delete(Event event, AppUser user) async {
    EventRules.authorize(event, user);
    await api.send('DELETE', '$_path/${event.id}');
  }
}
