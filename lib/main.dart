import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api/api_client.dart';
import 'core/env.dart';
import 'core/navigation/app_shell.dart';
import 'core/storage/json_store.dart';
import 'core/storage/secure_store.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/fake_auth_repository.dart';
import 'features/auth/data/http_auth_repository.dart';
import 'features/auth/presentation/auth_notifier.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/catalogue/data/fake_catalogue_repository.dart';
import 'features/catalogue/data/http_catalogue_repository.dart';
import 'features/catalogue/domain/catalogue_repository.dart';
import 'features/catalogue/presentation/catalogue_notifier.dart';
import 'features/community/data/fake_community_repository.dart';
import 'features/community/data/http_community_repository.dart';
import 'features/community/domain/community_repository.dart';
import 'features/community/presentation/community_notifier.dart';
import 'features/favorites/data/fake_favorites_repository.dart';
import 'features/favorites/data/http_favorites_repository.dart';
import 'features/favorites/domain/favorites_repository.dart';
import 'features/favorites/presentation/favorites_notifier.dart';
import 'features/my_events/data/fake_personal_event_repository.dart';
import 'features/my_events/data/http_personal_event_repository.dart';
import 'features/my_events/domain/personal_event_repository.dart';
import 'features/my_events/presentation/events_notifier.dart';
import 'features/registration/data/fake_registration_repository.dart';
import 'features/registration/data/http_registration_repository.dart';
import 'features/registration/domain/registration_repository.dart';
import 'features/registration/presentation/registration_notifier.dart';
import 'features/settings/presentation/settings_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = JsonStore(prefs);
  final secure = SecureStore();
  final client = http.Client();
  late final AuthNotifier auth;
  final publicCatalogue = ApiClient(
    client,
    host: Env.catalogueHost,
    store: secure,
  );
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
          : HttpCatalogueRepository(publicCatalogue, store);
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

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    if (!auth.resolved) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = auth.user;
    if (user == null) return const LoginScreen();
    return SessionScope(key: ValueKey(user.id), child: const AppShell());
  }
}

class SessionScope extends StatefulWidget {
  const SessionScope({super.key, required this.child});
  final Widget child;
  @override
  State<SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<SessionScope> {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthNotifier>().user;
    if (user == null) return const SizedBox.shrink();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create:
              (context) => CatalogueNotifier(
                context.read<CatalogueRepository>(),
                defaultCategory: context.read<SettingsNotifier>().category,
              )..load(),
        ),
        ChangeNotifierProvider(
          create:
              (context) =>
                  EventsNotifier(context.read<PersonalEventRepository>(), user)
                    ..load(),
        ),
        ChangeNotifierProvider(
          create:
              (context) => FavoritesNotifier(
                context.read<FavoritesRepository>(),
                user.id,
              )..load(),
        ),
        ChangeNotifierProvider(
          create:
              (context) => RegistrationNotifier(
                context.read<RegistrationRepository>(),
                user,
              )..load(),
        ),
        ChangeNotifierProvider(
          create:
              (context) =>
                  CommunityNotifier(context.read<CommunityRepository>(), user)
                    ..load(),
        ),
      ],
      child: widget.child,
    );
  }
}
