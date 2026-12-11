import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../../core/env.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/widgets/event_artwork.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../catalogue/domain/event.dart';
import '../../community/domain/community_item.dart';
import '../../community/presentation/comments_screen.dart';
import '../../community/presentation/community_notifier.dart';
import 'reel_info_sheet.dart';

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
  bool _loading = false;
  bool _paused = false;
  bool _foreground = true;
  bool _openingInfo = false;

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
    if (media == null || media.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _error = 'This reel has no video attached.';
          _loading = false;
        });
      }
      return;
    }
    if (Env.useFakes && !media.startsWith('assets/')) {
      if (mounted) {
        setState(() {
          _error = 'Network media is disabled in offline mode.';
          _loading = false;
        });
      }
      return;
    }
    final controller =
        media.startsWith('assets/')
            ? VideoPlayerController.asset(media)
            : VideoPlayerController.networkUrl(Uri.parse(media));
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
  Widget build(BuildContext context) {
    final vm = context.watch<CommunityNotifier>();
    final reel = widget.reel;
    final controller = _controller;
    final padding = MediaQuery.paddingOf(context);
    final bottomOffset = padding.bottom + 24;
    final liking = vm.isLiking(reel.id);
    final saving = vm.isSaving(reel.id);
    final liked = reel.likes.contains(vm.user.id);
    final saved = reel.saves.contains(vm.user.id);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          EventArtwork(
            seed: reel.id,
            height: double.infinity,
            label: reel.author,
          ),
          if (controller != null && controller.value.isInitialized)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _paused = !_paused);
                  unawaited(_paused ? controller.pause() : controller.play());
                },
                child: ClipRect(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width:
                          controller.value.size.width > 0
                              ? controller.value.size.width
                              : 9,
                      height:
                          controller.value.size.height > 0
                              ? controller.value.size.height
                              : 16,
                      child: VideoPlayer(controller),
                    ),
                  ),
                ),
              ),
            ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x66000000),
                    Colors.transparent,
                    Color(0xB3000000),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          if (_loading)
            const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            ),
          IgnorePointer(
            child: Center(
              child: AnimatedOpacity(
                opacity: _paused ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Colors.black45,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
              ),
            ),
          ),
          if (_error != null) _errorView(),
          Positioned(
            left: 16,
            right: 80,
            bottom: bottomOffset + 12,
            child: _authorBlock(context, reel),
          ),
          Positioned(
            right: 12,
            bottom: bottomOffset + 12,
            child: _actionRail(context, vm, reel, liked, saved, liking, saving),
          ),
          if (controller != null && controller.value.isInitialized)
            Positioned(
              left: 16,
              right: 16,
              bottom: bottomOffset,
              child: VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                padding: EdgeInsets.zero,
                colors: const VideoProgressColors(
                  playedColor: Color(0xFFBDA7FF),
                  bufferedColor: Colors.white24,
                  backgroundColor: Colors.white12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_off_outlined,
            color: Colors.white70,
            size: 36,
          ),
          const SizedBox(height: 10),
          Text(
            _error ?? '',
            style: const TextStyle(color: Colors.white, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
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
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ),
  );

  Widget _authorBlock(BuildContext context, CommunityItem reel) {
    final initial =
        reel.author.trim().isNotEmpty
            ? reel.author.trim().substring(0, 1).toUpperCase()
            : 'Q';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                reel.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          reel.text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        _infoPill(context, reel),
      ],
    );
  }

  Widget _infoPill(BuildContext context, CommunityItem reel) => Semantics(
    button: true,
    label: reel.eventId != null ? 'Discover event' : 'Clip details',
    child: InkWell(
      key: Key('reel-info-${reel.id}'),
      onTap: _openingInfo ? null : () => _openInfo(context),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_openingInfo)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else
              const Icon(
                Icons.info_outline_rounded,
                color: Colors.white,
                size: 15,
              ),
            const SizedBox(width: 6),
            Text(
              reel.eventId != null ? 'Discover event' : 'Clip details',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _actionRail(
    BuildContext context,
    CommunityNotifier vm,
    CommunityItem reel,
    bool liked,
    bool saved,
    bool liking,
    bool saving,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _railAction(
        buttonKey: Key('reel-like-${reel.id}'),
        icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        label: '${reel.likes.length}',
        tooltip: liked ? 'Unlike' : 'Like',
        active: liked,
        activeColor: const Color(0xFFFF4D6D),
        busy: liking,
        onTap:
            liking
                ? null
                : () async {
                  if (reel.id.startsWith('local-video-')) {
                    _showLocalHint(context);
                    return;
                  }
                  final state = context.read<CommunityNotifier>();
                  await state.react(reel);
                  if (context.mounted) showFailure(context, state.error);
                },
      ),
      _railAction(
        buttonKey: Key('reel-save-${reel.id}'),
        icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        label: saved ? 'Saved' : 'Save',
        tooltip: saved ? 'Remove save' : 'Save',
        active: saved,
        activeColor: const Color(0xFFBDA7FF),
        busy: saving,
        onTap:
            saving
                ? null
                : () async {
                  if (reel.id.startsWith('local-video-')) {
                    _showLocalHint(context);
                    return;
                  }
                  final state = context.read<CommunityNotifier>();
                  await state.react(reel, save: true);
                  if (context.mounted) showFailure(context, state.error);
                },
      ),
      _railAction(
        icon: Icons.chat_bubble_outline_rounded,
        label: 'Chat',
        tooltip: 'Comments',
        onTap: () {
          unawaited(_controller?.pause());
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: Routes.comments),
              builder: (_) => CommentsScreen(parentId: reel.id),
            ),
          );
        },
      ),
      _railAction(
        icon: Icons.ios_share_rounded,
        label: 'Share',
        tooltip: 'Share',
        onTap: () => shareText(context, '${reel.author}: ${reel.text}'),
      ),
      _railAction(
        icon: Icons.more_horiz_rounded,
        label: 'More',
        tooltip: 'More actions',
        onTap: () => _moreSheet(context),
      ),
    ],
  );

  Widget _railAction({
    Key? buttonKey,
    required IconData icon,
    required String label,
    required String tooltip,
    bool active = false,
    Color activeColor = Colors.white,
    bool busy = false,
    VoidCallback? onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: buttonKey,
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          onPressed: onTap,
          icon: AnimatedScale(
            scale: active ? 1.15 : 1.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child:
                busy
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : Icon(
                      icon,
                      color: active ? activeColor : Colors.white,
                      size: 25,
                    ),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  void _showLocalHint(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Local asset preview clips cannot be synced to the server.',
        ),
      ),
    );
  }

  Future<void> _openInfo(BuildContext context) async {
    setState(() => _openingInfo = true);
    await _controller?.pause();
    if (!context.mounted) return;
    Event? event;
    try {
      final eventId = widget.reel.eventId;
      event =
          eventId != null && eventId.isNotEmpty
              ? await resolveEventById(context, eventId)
              : null;
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
      if (mounted) setState(() => _openingInfo = false);
      return;
    }
    if (!mounted) return;
    setState(() => _openingInfo = false);
    if (context.mounted) {
      await showReelInfoSheet(context, reel: widget.reel, event: event);
    }
  }

  Future<void> _moreSheet(BuildContext context) async {
    final vm = context.read<CommunityNotifier>();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder:
          (sheet) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.person_add_alt_1_outlined),
                  title: Text('Follow ${widget.reel.author}'),
                  onTap: () async {
                    Navigator.pop(sheet);
                    final ok = await vm.follow(widget.reel.authorId);
                    if (context.mounted) {
                      if (ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Organizer followed.')),
                        );
                      } else {
                        showFailure(context, vm.error);
                      }
                    }
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.flag_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: const Text('Report Reel'),
                  onTap: () async {
                    Navigator.pop(sheet);
                    await _report(context);
                  },
                ),
              ],
            ),
          ),
    );
  }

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
