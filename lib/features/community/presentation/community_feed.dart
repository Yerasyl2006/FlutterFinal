import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import 'community_notifier.dart';
import 'comments_screen.dart';

class CommunityFeed extends StatelessWidget {
  const CommunityFeed({super.key});
  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final vm = context.watch<CommunityNotifier>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: vm.busy ? null : () => _compose(context),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Share something with the community'),
        ),
        const SizedBox(height: 12),
        AsyncView(
          busy: vm.busy,
          error: vm.error,
          empty: vm.posts.isEmpty,
          retry: () => context.read<CommunityNotifier>().load(),
          emptyTitle: 'Start the conversation',
          emptyText: 'Your next connection could start with a simple hello.',
          emptyAction: () => _compose(context),
          emptyLabel: 'Write a post',
          child: Column(
            children: [
              for (final post in vm.posts.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              child: Text(
                                post.author.isEmpty
                                    ? 'Q'
                                    : post.author.substring(0, 1),
                              ),
                            ),
                            title: Text(post.author),
                            subtitle: Text(
                              post.createdAt.toLocal().toString().substring(
                                0,
                                16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(post.text, style: const TextStyle(height: 1.6)),
                          if (post.eventId != null)
                            TextButton.icon(
                              onPressed: () async {
                                try {
                                  final event = await resolveEventById(
                                    context,
                                    post.eventId ?? '',
                                  );
                                  if (context.mounted) {
                                    openEvent(context, event);
                                  }
                                } catch (error) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('$error')),
                                    );
                                  }
                                }
                              },
                              icon: const Icon(
                                Icons.north_east_rounded,
                                size: 16,
                              ),
                              label: const Text('Discover this event'),
                            ),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton.icon(
                                onPressed:
                                    vm.busy
                                        ? null
                                        : () async {
                                          final state =
                                              context.read<CommunityNotifier>();
                                          await state.react(post);
                                          if (context.mounted) {
                                            showFailure(context, state.error);
                                          }
                                        },
                                icon: Icon(
                                  post.likes.contains(vm.user.id)
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 19,
                                ),
                                label: Text('${post.likes.length}'),
                              ),
                              IconButton(
                                tooltip: 'Comments',
                                onPressed:
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        settings: const RouteSettings(
                                          name: Routes.comments,
                                        ),
                                        builder:
                                            (_) => CommentsScreen(
                                              parentId: post.id,
                                            ),
                                      ),
                                    ),
                                icon: const Icon(
                                  Icons.chat_bubble_outline,
                                  size: 19,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Share post',
                                onPressed:
                                    () => shareText(
                                      context,
                                      '${post.author}: ${post.text}',
                                    ),
                                icon: const Icon(
                                  Icons.ios_share_rounded,
                                  size: 19,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _compose(BuildContext context) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            title: const Text('A thought worth sharing'),
            content: TextField(
              controller: controller,
              maxLines: 5,
              maxLength: 2000,
              decoration: const InputDecoration(
                hintText: 'What’s happening in your world?',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (controller.text.trim().isNotEmpty) {
                    Navigator.pop(dialog, controller.text.trim());
                  }
                },
                child: const Text('Post'),
              ),
            ],
          ),
    );
    controller.dispose();
    if (text == null || !context.mounted) return;
    final vm = context.read<CommunityNotifier>();
    await vm.send('post', text);
    if (context.mounted) showFailure(context, vm.error);
  }
}
