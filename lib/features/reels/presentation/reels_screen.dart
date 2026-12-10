import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../community/presentation/community_notifier.dart';
import 'reel_player.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key, required this.active});
  final bool active;
  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  int _index = 0;
  bool _events = false;
  void _retry() {
    setState(() => _index = 0);
    unawaited(context.read<CommunityNotifier>().load());
  }

  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final vm = context.watch<CommunityNotifier>();
    final items =
        _events ? vm.reels.where((r) => r.eventId != null).toList() : vm.reels;
    return Scaffold(
      backgroundColor: const Color(0xFF111526),
      body: SafeArea(
        child: Stack(
          children: [
            AsyncView(
              busy: vm.busy,
              error: vm.error,
              empty: items.isEmpty,
              retry: _retry,
              emptyTitle: 'A new perspective awaits',
              emptyText: 'No videos in this feed yet.',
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
              top: 10,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed:
                        () => setState(() {
                          _events = false;
                          _index = 0;
                        }),
                    child: Text(
                      'For you',
                      style: TextStyle(
                        color: _events ? Colors.white54 : Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Text(' / ', style: TextStyle(color: Colors.white38)),
                  TextButton(
                    onPressed:
                        () => setState(() {
                          _events = true;
                          _index = 0;
                        }),
                    child: Text(
                      'Events',
                      style: TextStyle(
                        color: _events ? Colors.white : Colors.white54,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
