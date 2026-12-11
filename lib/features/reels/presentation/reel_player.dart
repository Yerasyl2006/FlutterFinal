import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../../core/env.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/widgets/event_artwork.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../community/domain/community_item.dart';
import '../../community/presentation/comments_screen.dart';
import '../../community/presentation/community_notifier.dart';

class ReelPlayer extends StatefulWidget {
  const ReelPlayer({super.key, required this.reel, required this.active});
  final CommunityItem reel;
  final bool active;
  @override
  State<ReelPlayer> createState() => _ReelPlayerState();
}

class _ReelPlayerState extends State<ReelPlayer> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  String? _error;
  bool _loading = false, _paused = false, _foreground = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active) unawaited(_initialize());
  }

  Future<void> _initialize() async {
    if (_loading || _controller != null) return;
    _loading = true;
    final media = widget.reel.media;
    if (media == null) {
      setState(() {
        _error = 'This video has no media attached.';
        _loading = false;
      });
      return;
    }
    final controller =
        media.startsWith('assets/')
            ? VideoPlayerController.asset(media)
            : VideoPlayerController.networkUrl(Uri.parse(media));
    if (Env.useFakes && !media.startsWith('assets/')) {
      await controller.dispose();
      setState(() {
        _error = 'Network media is disabled in offline mode.';
        _loading = false;
      });
      return;
    }
    _controller = controller;
    controller.addListener(_playbackChanged);
    try {
      await controller.initialize();
      await controller.setLooping(true);
      if (mounted && widget.active && !_paused && _foreground) {
        await controller.play();
      }
    } catch (error) {
      _error = 'Could not play this video. $error';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _playbackChanged() {
    final value = _controller?.value;
    if (mounted &&
        value != null &&
        value.hasError &&
        _error != value.errorDescription) {
      setState(
        () => _error = value.errorDescription ?? 'Video playback failed.',
      );
    }
  }

  @override
  void didUpdateWidget(covariant ReelPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_paused && _foreground) {
      if (_controller == null) {
        unawaited(_initialize());
      } else {
        unawaited(_controller?.play());
      }
    } else {
      unawaited(_controller?.pause());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state != AppLifecycleState.resumed) {
      unawaited(_controller?.pause());
    } else if (widget.active && !_paused && _foreground) {
      unawaited(_controller?.play());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.removeListener(_playbackChanged);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final vm = context.watch<CommunityNotifier>();
    final reel = widget.reel;
    final controller = _controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        EventArtwork(
          seed: reel.id,
          height: double.infinity,
          label: 'The next\nbig thing\nis you.',
        ),
        if (controller != null && controller.value.isInitialized)
          GestureDetector(
            onTap: () {
              setState(() => _paused = !_paused);
              unawaited(_paused ? controller.pause() : controller.play());
            },
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black38, Colors.transparent, Colors.black87],
              stops: [0, .45, 1],
            ),
          ),
        ),
        if (_loading)
          const Center(child: CircularProgressIndicator(color: Colors.white)),
        if (_paused)
          const Center(
            child: Icon(
              Icons.play_circle_outline,
              color: Colors.white,
              size: 64,
            ),
          ),
        if (_error != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _error ?? '',
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed:
                        _loading
                            ? null
                            : () async {
                              if (_loading) return;
                              final previous = _controller;
                              previous?.removeListener(_playbackChanged);
                              _controller = null;
                              setState(() {
                                _error = null;
                                _loading = true;
                              });
                              await previous?.dispose();
                              if (!mounted) return;
                              _loading = false;
                              await _initialize();
                            },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        Positioned(
          left: 24,
          right: 85,
          bottom: 40,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                reel.author,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                reel.text,
                style: const TextStyle(color: Colors.white, height: 1.5),
              ),
              const SizedBox(height: 16),
              if (reel.eventId != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                  ),
                  onPressed: () async {
                    await _controller?.pause();
                    if (!context.mounted) return;
                    try {
                      final event = await resolveEventById(
                        context,
                        reel.eventId ?? '',
                      );
                      if (context.mounted) openEvent(context, event);
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('$error')));
                      }
                    }
                  },
                  icon: const Icon(Icons.north_east_rounded, size: 16),
                  label: const Text('Discover event'),
                ),
            ],
          ),
        ),
        Positioned(
          right: 12,
          bottom: 50,
          child: Column(
            children: [
              _action(
                reel.likes.contains(vm.user.id)
                    ? Icons.favorite
                    : Icons.favorite_border,
                '${reel.likes.length}',
                vm.busy
                    ? null
                    : () async {
                      final state = context.read<CommunityNotifier>();
                      await state.react(reel);
                      if (context.mounted) showFailure(context, state.error);
                    },
              ),
              _action(Icons.chat_bubble_outline, 'Chat', () {
                unawaited(_controller?.pause());
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: Routes.comments),
                    builder: (_) => CommentsScreen(parentId: reel.id),
                  ),
                );
              }),
              _action(
                Icons.ios_share,
                'Share',
                () => shareText(context, '${reel.author}: ${reel.text}'),
              ),
              _action(
                reel.saves.contains(vm.user.id)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
                'Save',
                vm.busy
                    ? null
                    : () async {
                      final state = context.read<CommunityNotifier>();
                      await state.react(reel, save: true);
                      if (context.mounted) showFailure(context, state.error);
                    },
              ),
              _action(
                Icons.person_add_alt_1_outlined,
                'Follow',
                vm.busy
                    ? null
                    : () async {
                      final state = context.read<CommunityNotifier>();
                      final ok = await state.follow(reel.authorId);
                      if (context.mounted) {
                        if (ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Organizer followed.'),
                            ),
                          );
                        } else {
                          showFailure(context, state.error);
                        }
                      }
                    },
              ),
              _action(Icons.more_horiz, 'More', () => _report(context)),
            ],
          ),
        ),
        if (controller != null && controller.value.isInitialized)
          Positioned(
            bottom: 12,
            left: 20,
            right: 20,
            child: VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              colors: const VideoProgressColors(
                playedColor: Color(0xFFBDA7FF),
                bufferedColor: Colors.white24,
                backgroundColor: Colors.white12,
              ),
            ),
          ),
      ],
    );
  }

  Widget _action(IconData icon, String label, VoidCallback? action) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      children: [
        IconButton(
          tooltip: label,
          onPressed: action,
          icon: Icon(
            icon,
            color: action == null ? Colors.white38 : Colors.white,
            size: 27,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)),
      ],
    ),
  );
  Future<void> _report(BuildContext context) async {
    if (!await confirm(
          context,
          'Report this Reel?',
          'Send this item to the moderation team for review.',
          action: 'Report',
        ) ||
        !context.mounted) {
      return;
    }
    final state = context.read<CommunityNotifier>();
    final ok = await state.send(
      'report',
      'User requested content review',
      parentId: widget.reel.id,
    );
    if (context.mounted) {
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted for review.')),
        );
      } else {
        showFailure(context, state.error);
      }
    }
  }
}
