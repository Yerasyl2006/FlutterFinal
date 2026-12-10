import 'dart:math';
import '../../../core/api/api_exception.dart';
import '../../../core/state/feature_notifier.dart';
import '../../auth/domain/app_user.dart';
import '../domain/community_item.dart';
import '../domain/community_repository.dart';

class CommunityNotifier extends FeatureNotifier {
  CommunityNotifier(this.repository, this.user);
  final CommunityRepository repository;
  final AppUser user;
  List<CommunityItem> posts = const [], reels = const [];
  Future<bool> load() => run(() async {
    posts = await repository.list('post');
    reels = await repository.list('reel');
  });
  Future<bool> react(CommunityItem item, {bool save = false}) => run(() async {
    final values = [...(save ? item.saves : item.likes)];
    values.contains(user.id) ? values.remove(user.id) : values.add(user.id);
    final result = await repository.update(
      save ? item.copyWith(saves: values) : item.copyWith(likes: values),
    );
    posts = List.unmodifiable(posts.map((e) => e.id == result.id ? result : e));
    reels = List.unmodifiable(reels.map((e) => e.id == result.id ? result : e));
  });
  String _id() =>
      List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
  Future<bool> send(
    String kind,
    String text, {
    String? parentId,
    String? eventId,
  }) => run(() async {
    if (text.trim().isEmpty) {
      throw const ClientException('Write a message first.');
    }
    await repository.create(
      CommunityItem(
        id: _id(),
        kind: kind,
        authorId: user.id,
        author: user.name,
        text: text.trim(),
        createdAt: DateTime.now().toUtc(),
        parentId: parentId,
        eventId: eventId,
      ),
    );
    if (kind == 'post') posts = await repository.list('post');
  });
  Future<bool> follow(String organizerId) => run(() async {
    if (organizerId == user.id) {
      throw const ClientException('This is your profile.');
    }
    final follows = await repository.list('follow', parentId: organizerId);
    if (follows.any((f) => f.authorId == user.id)) {
      throw const ClientException('You already follow this organizer.');
    }
    await repository.create(
      CommunityItem(
        id: 'follow-${user.id}-$organizerId',
        kind: 'follow',
        authorId: user.id,
        author: user.name,
        text: 'Following',
        createdAt: DateTime.now().toUtc(),
        parentId: organizerId,
      ),
    );
  });
}
