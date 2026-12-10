import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';
import 'registration.dart';

abstract interface class RegistrationRepository {
  Future<List<Registration>> list(String userId);
  Future<Registration> register(Event event, AppUser user);
  Future<Registration> checkIn(String payload, Event event, AppUser organizer);
}
