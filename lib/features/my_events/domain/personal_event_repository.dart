import '../../catalogue/domain/event.dart';
import '../../auth/domain/app_user.dart';

abstract interface class PersonalEventRepository {
  Future<List<Event>> getAll(String userId);
  Future<Event> getById(String id);
  Future<Event> create(Event event, AppUser user);
  Future<Event> update(Event event, AppUser user);
  Future<void> delete(Event event, AppUser user);
}
