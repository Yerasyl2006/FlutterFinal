import '../../catalogue/domain/event.dart';

abstract interface class FavoritesRepository {
  Future<List<Event>> list(String userId, String kind);
  Future<void> toggle(String userId, Event event, String kind);
}
