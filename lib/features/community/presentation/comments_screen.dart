import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/state/feature_notifier.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/ui_actions.dart';
import '../domain/community_item.dart';
import '../domain/community_repository.dart';
import 'community_notifier.dart';

class CommentsScreen extends StatefulWidget {
  const CommentsScreen({super.key, required this.parentId});
  final String parentId;
  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final _input = TextEditingController();
  final _state = FeatureNotifier();
  List<CommunityItem> _items = const [];
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() => _state
      .run(() async {
        _items = await context.read<CommunityRepository>().list(
          'comment',
          parentId: widget.parentId,
        );
      })
      .then((_) {});
  Future<void> _send() async {
    final vm = context.read<CommunityNotifier>();
    final ok = await vm.send('comment', _input.text, parentId: widget.parentId);
    if (!mounted) return;
    if (ok) {
      _input.clear();
      await _load();
    } else {
      showFailure(context, vm.error);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final community = context.watch<CommunityNotifier>();
    return Scaffold(
      appBar: AppBar(title: const Text('The conversation')),
      body: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: _state,
              builder:
                  (context, _) => RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        AsyncView(
                          busy: _state.busy,
                          error: _state.error,
                          empty: _items.isEmpty,
                          retry: _load,
                          emptyTitle: 'Be the first to say hello',
                          emptyText: 'Share a thought or ask a question.',
                          emptyLabel: 'Refresh',
                          child: Column(
                            children: [
                              for (final item in _items)
                                ListTile(
                                  leading: CircleAvatar(
                                    child: Text(item.author.substring(0, 1)),
                                  ),
                                  title: Text(item.author),
                                  subtitle: Text(
                                    '${item.text}\n${item.createdAt.toLocal().toString().substring(0, 16)}',
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom * 0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      maxLines: 3,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Add to the conversation…',
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Send comment',
                    onPressed: community.busy ? null : _send,
                    icon:
                        community.busy
                            ? const SizedBox(
                              width: 18,
                              height: 18,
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
    );
  }
}
