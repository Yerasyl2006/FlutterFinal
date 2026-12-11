import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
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
  Registration _parse(dynamic json) {
    try {
      return Registration.fromJson(json as Map<String, dynamic>);
    } on TypeError catch (error) {
      throw BadResponseException('Registration field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Registration date: $error');
    }
  }

  @override
  Future<List<Registration>> list(String userId) async {
    final result = await api.send('GET', _path, query: {'userId': userId});
    if (result is! List) {
      throw const BadResponseException('Registration list: expected array.');
    }
    return List.unmodifiable(result.map(_parse));
  }

  @override
  Future<Registration> register(Event event, AppUser user) async =>
      _parse(await api.send('POST', _path, body: {'eventId': event.id}));

  @override
  Future<Registration> checkIn(
    String payload,
    Event event,
    AppUser organizer,
  ) async {
    EventRules.authorize(event, organizer);
    return _parse(
      await api.send(
        'POST',
        '$_path/check-in',
        body: {'payload': payload, 'eventId': event.id},
      ),
    );
  }
}
