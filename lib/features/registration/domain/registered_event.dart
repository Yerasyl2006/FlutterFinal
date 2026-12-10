import '../../catalogue/domain/event.dart';
import '../../../core/api/api_exception.dart';
import 'registration.dart';

class RegisteredEvent {
  const RegisteredEvent(this.registration, this.event);
  factory RegisteredEvent.join(
    Registration registration,
    Iterable<Event> catalogue,
  ) {
    for (final event in catalogue) {
      if (event.id == registration.eventId) {
        return RegisteredEvent(registration, event);
      }
    }
    throw const NotFoundException();
  }

  final Registration registration;
  final Event event;
  bool get matches => registration.eventId == event.id;
  String get title => event.title;
}
