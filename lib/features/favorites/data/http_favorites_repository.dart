import '../../../core/api/api_client.dart';
import '../../../core/env.dart';
import '../../catalogue/domain/event.dart';
import '../domain/favorites_repository.dart';

class HttpFavoritesRepository implements FavoritesRepository {
  HttpFavoritesRepository(this.api);
  final ApiClient api;
  @override
  Future<List<Event>> list(String userId, String kind) async =>
      List.unmodifiable(
        (await api.send(
                  'GET',
                  '${Env.backendPath}/$kind',
                  query: {'userId': userId},
                )
                as List)
            .map((j) => Event.fromJson(j as Map<String, dynamic>)),
      );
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
