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
  final Set<String> _pendingLikes = <String>{};
  final Set<String> _pendingSaves = <String>{};

  bool isLiking(String id) => _pendingLikes.contains(id);
  bool isSaving(String id) => _pendingSaves.contains(id);

  Future<bool> load() => run(() async {
    posts = await repository.list('post');
    reels = await repository.list('reel');
  });

  Future<bool> react(CommunityItem item, {bool save = false}) async {
    if (isDisposed) return false;
    final pending = save ? _pendingSaves : _pendingLikes;
    if (pending.contains(item.id)) return false;

    final prevPosts = posts;
    final prevReels = reels;
    final values = [...(save ? item.saves : item.likes)];
    values.contains(user.id) ? values.remove(user.id) : values.add(user.id);
    final optimistic =
        save ? item.copyWith(saves: values) : item.copyWith(likes: values);

    pending.add(item.id);
    posts = List.unmodifiable(
      posts.map((e) => e.id == item.id ? optimistic : e),
    );
    reels = List.unmodifiable(
      reels.map((e) => e.id == item.id ? optimistic : e),
    );
    error = null;
    emit();

    try {
      final result = await repository.update(optimistic);
      if (isDisposed) return false;
      posts = List.unmodifiable(
        posts.map((e) => e.id == result.id ? result : e),
      );
      reels = List.unmodifiable(
        reels.map((e) => e.id == result.id ? result : e),
      );
      return true;
    } on ApiException catch (failure) {
      if (!isDisposed) {
        posts = prevPosts;
        reels = prevReels;
        error = failure;
      }
      return false;
    } catch (_) {
      if (!isDisposed) {
        posts = prevPosts;
        reels = prevReels;
        error = const BadResponseException('Unexpected operation failure.');
      }
      return false;
    } finally {
      pending.remove(item.id);
      emit();
    }
  }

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
