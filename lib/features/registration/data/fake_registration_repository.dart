import 'dart:math';
import '../../../core/api/api_exception.dart';
import '../../../core/storage/json_store.dart';
import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';
import '../../my_events/domain/event_rules.dart';
import '../domain/registration.dart';
import '../domain/registration_repository.dart';

class FakeRegistrationRepository implements RegistrationRepository {
  FakeRegistrationRepository(this.store);
  final JsonStore store;
  ApiException? failNext;
  void _check() {
    final e = failNext;
    failNext = null;
    if (e != null) throw e;
  }

  List<Registration> _read() =>
      (store.read('demo_registrations') as List? ?? [])
          .map((j) => Registration.fromJson(j as Map<String, dynamic>))
          .toList();
  Future<void> _write(List<Registration> items) =>
      store.write('demo_registrations', items.map((r) => r.toJson()).toList());
  @override
  Future<List<Registration>> list(String userId) async {
    _check();
    return List.unmodifiable(_read().where((r) => r.userId == userId));
  }

  @override
  Future<Registration> register(Event event, AppUser user) async {
    _check();
    if (!event.published) {
      throw const ClientException('This event is not open for registration.');
    }
    final all = _read();
    if (all.any((r) => r.eventId == event.id && r.userId == user.id)) {
      throw const ClientException(
        'You are already registered. Open your ticket.',
      );
    }
    if (event.capacity != null &&
        all.where((r) => r.eventId == event.id).length >=
            (event.capacity ?? 0)) {
      throw const ClientException('This event is full.');
    }
    final id =
        List.generate(
          16,
          (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
    final registration = Registration(
      id: id,
      userId: user.id,
      eventId: event.id,
      createdAt: DateTime.now().toUtc(),
    );
    all.add(registration);
    await _write(all);
    return registration;
  }

  @override
  Future<Registration> checkIn(
    String payload,
    Event event,
    AppUser organizer,
  ) async {
    _check();
    EventRules.authorize(event, organizer);
    final parts = payload.split(':');
    if (parts.length != 4 ||
        parts[0] != 'qadam' ||
        parts[1] != 'v1' ||
        parts[2] != event.id) {
      throw const ClientException('Invalid QR code or wrong event.');
    }
    final all = _read();
    final index = all.indexWhere(
      (r) => r.id == parts[3] && r.eventId == event.id,
    );
    if (index < 0) throw const NotFoundException();
    if (all[index].attended) {
      throw const ClientException('Attendance was already confirmed.');
    }
    final result = all[index].copyWith(attended: true);
    all[index] = result;
    await _write(all);
    return result;
  }
}
