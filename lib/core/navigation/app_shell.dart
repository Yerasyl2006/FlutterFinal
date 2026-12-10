import 'package:flutter/material.dart';
import 'package:flutter/services.dart' as platform;
import '../../features/catalogue/presentation/explore_screen.dart';
import '../../features/create_event/presentation/create_event_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/reels/presentation/reels_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialIndex = 1});
  final int initialIndex;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 1;
  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  final _keys = List.generate(4, (_) => GlobalKey<NavigatorState>());
  final _createKey = GlobalKey<CreateEventState>();
  final _profileKey = GlobalKey<ProfileScreenState>();
  final _reelsActive = ValueNotifier<bool>(false);
  late final _observer = _ReelsObserver(_updateVideo);
  void _updateVideo() {
    _reelsActive.value = _index == 2 && _observer.depth <= 1;
  }

  Future<void> _select(int value) async {
    if (value == _index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (mounted) {
      setState(() => _index = value);
      _updateVideo();
    }
  }

  @override
  void dispose() {
    _reelsActive.dispose();
    super.dispose();
  }

  Widget _tab(int index) => switch (index) {
    0 => CreateEventScreen(
      key: _createKey,
      onSaved: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
        _keys[3].currentState?.popUntil((route) => route.isFirst);
        _profileKey.currentState?.showMyEvents();
        setState(() => _index = 3);
        _updateVideo();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event saved. Find it in My Events.')),
        );
      },
    ),
    1 => const ExploreScreen(),
    2 => ValueListenableBuilder<bool>(
      valueListenable: _reelsActive,
      builder: (_, active, child) => ReelsScreen(active: active),
    ),
    _ => ProfileScreen(key: _profileKey),
  };
  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) async {
      if (!didPop) {
        final nav = _keys[_index].currentState;
        if (nav?.canPop() ?? false) {
          await nav?.maybePop();
        } else if (_index != 1) {
          if (_index == 0) {
            if (!await (_createKey.currentState?.canLeave() ??
                Future.value(true))) {
              return;
            }
            _createKey.currentState?.discardDraft();
          }
          await _select(1);
        } else {
          await platform.SystemNavigator.pop();
        }
      }
    },
    child: Scaffold(
      body: IndexedStack(
        index: _index,
        children: List.generate(
          4,
          (index) => TickerMode(
            enabled: _index == index,
            child: Navigator(
              key: _keys[index],
              observers: index == 2 ? [_observer] : [],
              onGenerateRoute:
                  (_) => MaterialPageRoute<void>(builder: (_) => _tab(index)),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            selectedIcon: Icon(Icons.add_box_rounded),
            label: 'Create',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.play_circle_outline),
            selectedIcon: Icon(Icons.play_circle_rounded),
            label: 'Reels',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    ),
  );
}

class _ReelsObserver extends NavigatorObserver {
  _ReelsObserver(this.changed);
  final VoidCallback changed;
  int depth = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    depth++;
    changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    depth--;
    changed();
  }
}
