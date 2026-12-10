import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../catalogue/domain/event.dart';
import '../../community/domain/community_repository.dart';
import '../../community/presentation/community_notifier.dart';
import '../../registration/domain/registration_repository.dart';
import 'chat_notifier.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.event});
  final Event event;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatNotifier _state;
  final _input = TextEditingController();
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _state = ChatNotifier(
      context.read<CommunityRepository>(),
      context.read<RegistrationRepository>(),
      context.read<CommunityNotifier>().user.id,
      widget.event.id,
    );
    unawaited(_state.load());
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _state.load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _state.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_state.error != null || _state.busy) return;
    final vm = context.read<CommunityNotifier>();
    final ok = await vm.send(
      'message',
      _input.text,
      parentId: widget.event.id,
      eventId: widget.event.id,
    );
    if (!mounted) return;
    if (ok) {
      _input.clear();
      await _state.load();
    } else {
      showFailure(context, vm.error);
    }
  }

  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final community = context.watch<CommunityNotifier>();
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('The event group'),
            Text(
              widget.event.title,
              style: const TextStyle(fontSize: 12, color: Color(0xFF7B8AA0)),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _state,
        builder:
            (context, _) => Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      await _state.load();
                    },
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        AsyncView(
                          busy: _state.busy,
                          error: _state.error,
                          empty: _state.items.isEmpty,
                          retry: _state.load,
                          emptyTitle: 'Your people are here',
                          emptyText:
                              'Introduce yourself and start a conversation.',
                          emptyLabel: 'Refresh',
                          child: Column(
                            children: [
                              for (final message in _state.items)
                                Align(
                                  alignment:
                                      message.authorId == community.user.id
                                          ? Alignment.centerRight
                                          : Alignment.centerLeft,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      maxWidth: 350,
                                    ),
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color:
                                          message.authorId == community.user.id
                                              ? Theme.of(
                                                context,
                                              ).colorScheme.primaryContainer
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          message.author,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(message.text),
                                        const SizedBox(height: 6),
                                        Text(
                                          message.createdAt
                                              .toLocal()
                                              .toString()
                                              .substring(11, 16),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: Color(0xFF7B8AA0),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: 'Say hello…',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filled(
                          tooltip: 'Send message',
                          onPressed:
                              community.busy ||
                                      _state.error != null ||
                                      _state.busy
                                  ? null
                                  : _send,
                          icon:
                              community.busy
                                  ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(),
                                  )
                                  : const Icon(Icons.arrow_upward_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      ),
    );
  }
}
