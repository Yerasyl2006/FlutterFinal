import '../../../core/api/api_exception.dart';
import '../../../core/storage/json_store.dart';
import '../../catalogue/domain/event.dart';
import '../domain/favorites_repository.dart';

class FakeFavoritesRepository implements FavoritesRepository {
  FakeFavoritesRepository(this.store);
  final JsonStore store;
  ApiException? failNext;
  Duration delay = Duration.zero;
  void _check() {
    final e = failNext;
    failNext = null;
    if (e != null) throw e;
  }

  @override
  Future<List<Event>> list(String userId, String kind) async {
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    _check();
    return List.unmodifiable(
      (store.read('${kind}_$userId') as List? ?? []).map(
        (j) => Event.fromJson(j as Map<String, dynamic>),
      ),
    );
  }

  @override
  Future<void> toggle(String userId, Event event, String kind) async {
    _check();
    final all = [...await list(userId, kind)];
    all.any((e) => e.id == event.id)
        ? all.removeWhere((e) => e.id == event.id)
        : all.add(event);
    await store.write('${kind}_$userId', all.map((e) => e.toJson()).toList());
  }
}
