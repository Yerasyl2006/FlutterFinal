import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qadam_events/core/storage/json_store.dart';
import 'package:qadam_events/core/storage/secure_store.dart';
import 'package:qadam_events/core/theme/app_theme.dart';
import 'package:qadam_events/features/auth/data/fake_auth_repository.dart';
import 'package:qadam_events/features/auth/domain/app_user.dart';
import 'package:qadam_events/features/auth/presentation/auth_notifier.dart';
import 'package:qadam_events/features/catalogue/data/fake_catalogue_repository.dart';
import 'package:qadam_events/features/catalogue/domain/catalogue_repository.dart';
import 'package:qadam_events/features/catalogue/presentation/catalogue_notifier.dart';
import 'package:qadam_events/features/community/data/fake_community_repository.dart';
import 'package:qadam_events/features/community/domain/community_repository.dart';
import 'package:qadam_events/features/community/presentation/community_notifier.dart';
import 'package:qadam_events/features/favorites/data/fake_favorites_repository.dart';
import 'package:qadam_events/features/favorites/domain/favorites_repository.dart';
import 'package:qadam_events/features/favorites/presentation/favorites_notifier.dart';
import 'package:qadam_events/features/my_events/data/fake_personal_event_repository.dart';
import 'package:qadam_events/features/my_events/domain/personal_event_repository.dart';
import 'package:qadam_events/features/my_events/presentation/events_notifier.dart';
import 'package:qadam_events/features/registration/data/fake_registration_repository.dart';
import 'package:qadam_events/features/registration/domain/registration_repository.dart';
import 'package:qadam_events/features/registration/presentation/registration_notifier.dart';
import 'package:qadam_events/features/settings/presentation/settings_notifier.dart';
import 'package:qadam_events/features/weather/data/fake_weather_repository.dart';
import 'package:qadam_events/features/weather/domain/weather_repository.dart';

class MemorySecureStore extends SecureStore {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async {
    token = value;
  }

  @override
  Future<void> clear() async {
    token = null;
  }
}

class Harness {
  static const organizer = AppUser(
    id: 'organizer-1',
    name: 'Alex Morgan',
    email: 'organizer@qadam.demo',
    verified: true,
  );
  static const student = AppUser(
    id: 'student-1',
    name: 'Sam Lee',
    email: 'student@qadam.demo',
  );
  late JsonStore store;
  final secure = MemorySecureStore();
  late FakeAuthRepository authRepo;
  late FakePersonalEventRepository eventRepo;
  late FakeCommunityRepository communityRepo;
  late FakeRegistrationRepository registrationRepo;
  late FakeFavoritesRepository favoritesRepo;
  final catalogueRepo = FakeCatalogueRepository()..delay = Duration.zero;
  final weatherRepo = FakeWeatherRepository();
  late AuthNotifier auth;
  late CatalogueNotifier catalogue;
  late EventsNotifier events;
  late CommunityNotifier community;
  late RegistrationNotifier registrations;
  late FavoritesNotifier favorites;
  late SettingsNotifier settings;
  Future<void> init({bool signedIn = true, AppUser user = organizer}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    store = JsonStore(prefs);
    authRepo = FakeAuthRepository(store, secure);
    eventRepo = FakePersonalEventRepository(store);
    communityRepo = FakeCommunityRepository(store);
    registrationRepo = FakeRegistrationRepository(store);
    favoritesRepo = FakeFavoritesRepository(store);
    auth = AuthNotifier(authRepo)..resolved = true;
    if (signedIn) auth.user = user;
    catalogue = CatalogueNotifier(catalogueRepo);
    events = EventsNotifier(eventRepo, user);
    community = CommunityNotifier(communityRepo, user);
    registrations = RegistrationNotifier(registrationRepo, user);
    favorites = FavoritesNotifier(favoritesRepo, user.id);
    settings = SettingsNotifier(prefs);
    await catalogue.load();
    await events.load();
    await community.load();
    await registrations.load();
    await favorites.load();
  }

  Widget wrap(Widget child, {bool material = true}) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: catalogue),
      ChangeNotifierProvider.value(value: events),
      ChangeNotifierProvider.value(value: community),
      ChangeNotifierProvider.value(value: registrations),
      ChangeNotifierProvider.value(value: favorites),
      Provider<CatalogueRepository>.value(value: catalogueRepo),
      Provider<PersonalEventRepository>.value(value: eventRepo),
      Provider<CommunityRepository>.value(value: communityRepo),
      Provider<RegistrationRepository>.value(value: registrationRepo),
      Provider<FavoritesRepository>.value(value: favoritesRepo),
      Provider<WeatherRepository>.value(value: weatherRepo),
    ],
    child:
        material
            ? MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(),
              home: child,
            )
            : child,
  );
  void dispose() {
    auth.dispose();
    settings.dispose();
    catalogue.dispose();
    events.dispose();
    community.dispose();
    registrations.dispose();
    favorites.dispose();
  }
}
