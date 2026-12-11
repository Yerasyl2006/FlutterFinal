import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/env.dart';
import '../../catalogue/domain/event.dart';
import '../domain/favorites_repository.dart';

class HttpFavoritesRepository implements FavoritesRepository {
  HttpFavoritesRepository(this.api);
  final ApiClient api;
  Event _parse(dynamic json) {
    try {
      return Event.fromJson(json as Map<String, dynamic>);
    } on TypeError catch (error) {
      throw BadResponseException('Favorites field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Favorites date: $error');
    }
  }

  @override
  Future<List<Event>> list(String userId, String kind) async {
    final result = await api.send(
      'GET',
      '${Env.backendPath}/$kind',
      query: {'userId': userId},
    );
    if (result is! List) {
      throw const BadResponseException('Favorites list: expected array.');
    }
    return List.unmodifiable(result.map(_parse));
  }

  @override
  Future<void> toggle(String userId, Event event, String kind) async {
    final all = await list(userId, kind);
    if (all.any((e) => e.id == event.id)) {
      await api.send('DELETE', '${Env.backendPath}/$kind/${event.id}');
    } else {
      await api.send('POST', '${Env.backendPath}/$kind', body: event.toJson());
    }
  }
}
