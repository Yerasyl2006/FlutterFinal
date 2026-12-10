import '../../../core/api/api_client.dart';
import '../../../core/env.dart';
import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';
import '../../my_events/domain/event_rules.dart';
import '../domain/registration.dart';
import '../domain/registration_repository.dart';

class HttpRegistrationRepository implements RegistrationRepository {
  HttpRegistrationRepository(this.api);
  final ApiClient api;
  String get _path => '${Env.backendPath}/registrations';
  @override
  Future<List<Registration>> list(String userId) async => List.unmodifiable(
    (await api.send('GET', _path, query: {'userId': userId}) as List).map(
      (j) => Registration.fromJson(j as Map<String, dynamic>),
    ),
  );
  @override
  Future<Registration> register(Event event, AppUser user) async =>
      Registration.fromJson(
        await api.send('POST', _path, body: {'eventId': event.id})
            as Map<String, dynamic>,
      );
  @override
  Future<Registration> checkIn(
    String payload,
    Event event,
    AppUser organizer,
  ) async {
    EventRules.authorize(event, organizer);
    return Registration.fromJson(
      await api.send(
            'POST',
            '$_path/check-in',
            body: {'payload': payload, 'eventId': event.id},
          )
          as Map<String, dynamic>,
    );
  }
}
