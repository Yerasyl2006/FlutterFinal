import '../../../core/api/api_exception.dart';
import '../../../core/storage/json_store.dart';
import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';
import '../../catalogue/data/demo_events.dart';
import '../domain/event_rules.dart';
import '../domain/personal_event_repository.dart';

class FakePersonalEventRepository implements PersonalEventRepository {
  FakePersonalEventRepository(this.store);
  final JsonStore store;
  ApiException? failNext;
  List<Event> _read() {
    final raw = store.read('demo_events');
    return raw is List
        ? raw.map((e) => Event.fromJson(e as Map<String, dynamic>)).toList()
        : DemoEvents.all
            .take(2)
            .map(
              (e) => Event.fromJson({
                ...e.toJson(),
                'source': 'personal',
                'id': 'own-${e.id}',
              }),
            )
            .toList();
  }

  void _check() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  Future<void> _write(List<Event> events) =>
      store.write('demo_events', events.map((e) => e.toJson()).toList());
  @override
  Future<List<Event>> getAll(String userId) async {
    _check();
    return List.unmodifiable(_read().where((e) => e.ownerId == userId));
  }

  @override
  Future<Event> getById(String id) async {
    _check();
    return _read().firstWhere(
      (e) => e.id == id,
      orElse: () => throw const NotFoundException(),
    );
  }

  @override
  Future<Event> create(Event event, AppUser user) async {
    _check();
    EventRules.authorize(event, user);
    if (EventRules.endTime(event.startAt, event.endAt) != null) {
      throw const ClientException('End time must be after start time.');
    }
    final items = _read();
    final nextSequence = (store.prefs.getInt('event_sequence') ?? 0) + 1;
    final result = event.copyWith(id: 'own-$nextSequence', status: 'pending');
    await store.prefs.setInt('event_sequence', nextSequence);
    items.add(result);
    await _write(items);
    return result;
  }

  @override
  Future<Event> update(Event event, AppUser user) async {
    _check();
    EventRules.authorize(event, user);
    if (EventRules.endTime(event.startAt, event.endAt) != null) {
      throw const ClientException('End time must be after start time.');
    }
    final items = _read();
    final index = items.indexWhere((e) => e.id == event.id);
    if (index < 0) throw const NotFoundException();
    EventRules.authorize(items[index], user);
    items[index] = event;
    await _write(items);
    return event;
  }

  @override
  Future<void> delete(Event event, AppUser user) async {
    _check();
    EventRules.authorize(await getById(event.id), user);
    await _write(_read()..removeWhere((e) => e.id == event.id));
  }
}
