import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/auth/presentation/auth_notifier.dart';
import '../../features/catalogue/domain/catalogue_repository.dart';
import '../../features/catalogue/presentation/catalogue_notifier.dart';
import '../../features/community/domain/community_repository.dart';
import '../../features/community/presentation/community_notifier.dart';
import '../../features/favorites/domain/favorites_repository.dart';
import '../../features/favorites/presentation/favorites_notifier.dart';
import '../../features/my_events/domain/personal_event_repository.dart';
import '../../features/my_events/presentation/events_notifier.dart';
import '../../features/registration/domain/registration_repository.dart';
import '../../features/registration/presentation/registration_notifier.dart';
import '../../features/settings/presentation/settings_notifier.dart';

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
