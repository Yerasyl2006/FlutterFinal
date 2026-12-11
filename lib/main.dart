import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api/api_client.dart';
import 'core/env.dart';
import 'core/storage/json_store.dart';
import 'core/storage/secure_store.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/fake_auth_repository.dart';
import 'features/auth/data/http_auth_repository.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/auth/presentation/auth_notifier.dart';
import 'features/catalogue/data/fake_catalogue_repository.dart';
import 'features/catalogue/data/http_catalogue_repository.dart';
import 'features/catalogue/domain/catalogue_repository.dart';
import 'features/community/data/fake_community_repository.dart';
import 'features/community/data/http_community_repository.dart';
import 'features/community/domain/community_repository.dart';
import 'features/favorites/data/fake_favorites_repository.dart';
import 'features/favorites/data/http_favorites_repository.dart';
import 'features/favorites/domain/favorites_repository.dart';
import 'features/my_events/data/fake_personal_event_repository.dart';
import 'features/my_events/data/http_personal_event_repository.dart';
import 'features/my_events/domain/personal_event_repository.dart';
import 'features/registration/data/fake_registration_repository.dart';
import 'features/registration/data/http_registration_repository.dart';
import 'features/registration/domain/registration_repository.dart';
import 'features/settings/presentation/settings_notifier.dart';
import 'features/weather/data/fake_weather_repository.dart';
import 'features/weather/data/http_weather_repository.dart';
import 'features/weather/domain/weather_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = JsonStore(prefs);
  final secure = SecureStore();
  final client = createHttpClient();
  late final AuthNotifier auth;
  final geocodingApi = ApiClient(
    client,
    host: Env.geocodingHost,
    store: secure,
  );
  final weatherApi = ApiClient(client, host: Env.weatherHost, store: secure);
  final publicBackend = ApiClient(client, host: Env.backendHost, store: secure);
  final protectedBackend = ApiClient(
    client,
    host: Env.backendHost,
    store: secure,
    protected: true,
    onUnauthorized: () {
      scheduleMicrotask(() => unawaited(auth.expireSession()));
    },
  );
  auth = AuthNotifier(
    Env.useFakes
        ? FakeAuthRepository(store, secure)
        : HttpAuthRepository(publicBackend, protectedBackend, secure, store),
  );
  final catalogue =
      Env.useFakes
          ? FakeCatalogueRepository()
          : HttpCatalogueRepository(protectedBackend, store);
  final weather =
      Env.useFakes
          ? FakeWeatherRepository()
          : HttpWeatherRepository(geocodingApi, weatherApi, store);
  final events =
      Env.useFakes
          ? FakePersonalEventRepository(store)
          : HttpPersonalEventRepository(protectedBackend);
  final community =
      Env.useFakes
          ? FakeCommunityRepository(store)
          : HttpCommunityRepository(protectedBackend);
  final registrations =
      Env.useFakes
          ? FakeRegistrationRepository(store)
          : HttpRegistrationRepository(protectedBackend);
  final favorites =
      Env.useFakes
          ? FakeFavoritesRepository(store)
          : HttpFavoritesRepository(protectedBackend);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsNotifier(prefs)),
        ChangeNotifierProvider.value(value: auth),
        Provider<CatalogueRepository>.value(value: catalogue),
        Provider<PersonalEventRepository>.value(value: events),
        Provider<CommunityRepository>.value(value: community),
        Provider<RegistrationRepository>.value(value: registrations),
        Provider<FavoritesRepository>.value(value: favorites),
        Provider<WeatherRepository>.value(value: weather),
      ],
      child: const QadamApp(),
    ),
  );
  unawaited(auth.restore());
}

class QadamApp extends StatelessWidget {
  const QadamApp({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsNotifier>();
    return MaterialApp(
      title: 'Qadam Events',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      darkTheme: AppTheme.build(dark: true),
      themeMode: settings.themeMode,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en')],
      home: const AuthGate(),
    );
  }
}
