import '../../../core/state/feature_notifier.dart';
import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';
import '../domain/personal_event_repository.dart';

class EventsNotifier extends FeatureNotifier {
  EventsNotifier(this.repository, this.user);
  final PersonalEventRepository repository;
  final AppUser user;
  List<Event> items = const [];
  Future<bool> load() => run(() async {
    items = await repository.getAll(user.id);
  });
  Future<Event?> save(Event event, {required bool creating}) async {
    Event? result;
    await run(() async {
      result = await repository.save(event, user, creating: creating);
      items = await repository.getAll(user.id);
    });
    return result;
  }

  Future<bool> archive(Event event) => run(() async {
    await repository.save(
      event.copyWith(archived: !event.archived),
      user,
      creating: false,
    );
    items = await repository.getAll(user.id);
  });
  Future<bool> delete(Event event) => run(() async {
    await repository.delete(event, user);
    items = await repository.getAll(user.id);
  });
}
