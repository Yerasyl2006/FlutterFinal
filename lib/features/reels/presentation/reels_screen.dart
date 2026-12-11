import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../community/domain/community_item.dart';
import '../../community/presentation/community_notifier.dart';
import '../data/local_reels_loader.dart';
import 'reel_player.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({
    super.key,
    required this.active,
    this.localReelsLoader = LocalReelsLoader.discover,
  });

  final bool active;
  final Future<List<CommunityItem>> Function() localReelsLoader;

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  int _index = 0;
  bool _events = false;
  List<CommunityItem> _localReels = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_loadLocalReels());
  }

  Future<void> _loadLocalReels() async {
    final discovered = await widget.localReelsLoader();
    if (mounted) {
      setState(() => _localReels = discovered);
    }
  }

  void _retry() {
    setState(() => _index = 0);
    unawaited(_loadLocalReels());
    unawaited(context.read<CommunityNotifier>().load());
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CommunityNotifier>();
    final combined = <CommunityItem>[..._localReels, ...vm.reels];
    final items =
        _events ? combined.where((r) => r.eventId != null).toList() : combined;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: const Color(0xFF0E111E),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AsyncView(
            busy: vm.busy && items.isEmpty,
            error: items.isEmpty ? vm.error : null,
            empty: items.isEmpty,
            retry: _retry,
            emptyTitle: 'No reels yet',
            emptyText:
                'Add .mp4 clips to assets/reels/videos/ or check back for organizer videos.',
            emptyLabel: 'Refresh',
            child: PageView.builder(
              key: ValueKey(_events),
              scrollDirection: Axis.vertical,
              itemCount: items.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder:
                  (context, index) => ReelPlayer(
                    key: ValueKey(items[index].id),
                    reel: items[index],
                    active: widget.active && index == _index,
                  ),
            ),
          ),
          Positioned(
            top: topPadding + 10,
            left: 20,
            right: 20,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _tabChip('For you', !_events, () {
                      setState(() {
                        _events = false;
                        _index = 0;
                      });
                    }, buttonKey: const Key('reels-tab-for-you')),
                    _tabChip('Events', _events, () {
                      setState(() {
                        _events = true;
                        _index = 0;
                      });
                    }, buttonKey: const Key('reels-tab-events')),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabChip(
    String title,
    bool selected,
    VoidCallback onTap, {
    required Key buttonKey,
  }) => Semantics(
    button: true,
    selected: selected,
    label: title,
    child: InkWell(
      key: buttonKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color:
              selected
                  ? Colors.white.withValues(alpha: 0.18)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white60,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ),
  );
}
