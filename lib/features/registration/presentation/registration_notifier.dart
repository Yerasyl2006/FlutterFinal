import '../../../core/state/feature_notifier.dart';
import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';
import '../domain/registration.dart';
import '../domain/registration_repository.dart';

class RegistrationNotifier extends FeatureNotifier {
  RegistrationNotifier(this.repository, this.user);
  final RegistrationRepository repository;
  final AppUser user;
  List<Registration> items = const [];
  Registration? forEvent(String eventId) {
    final found = items.where((r) => r.eventId == eventId);
    return found.isEmpty ? null : found.first;
  }

  Future<bool> load() => run(() async {
    items = await repository.list(user.id);
  });
  Future<Registration?> register(Event event) async {
    Registration? result;
    await run(() async {
      result = await repository.register(event, user);
      items = await repository.list(user.id);
    });
    return result;
  }

  Future<bool> checkIn(String payload, Event event) => run(() async {
    await repository.checkIn(payload, event, user);
  });
}
