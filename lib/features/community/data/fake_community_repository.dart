import '../../../core/api/api_exception.dart';
import '../../../core/storage/json_store.dart';
import '../domain/community_item.dart';
import '../domain/community_repository.dart';

class FakeCommunityRepository implements CommunityRepository {
  FakeCommunityRepository(this.store);
  final JsonStore store;
  ApiException? failNext;
  void _check() {
    final e = failNext;
    failNext = null;
    if (e != null) throw e;
  }

  List<CommunityItem> _all() {
    final json = store.read('demo_community');
    if (json is List) {
      return json
          .map((e) => CommunityItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [
      CommunityItem(
        id: 'post-1',
        kind: 'post',
        authorId: 'community-1',
        author: 'Mira Chen',
        text:
            'The best part of a hackathon? The people you meet along the way. Who is joining our next community build?',
        createdAt: DateTime.utc(2026, 12, 10, 8),
        eventId: 'demo-0',
      ),
      CommunityItem(
        id: 'reel-1',
        kind: 'reel',
        authorId: 'community-1',
        author: 'Qadam Community',
        text: 'A little spark. A big idea. Your next chapter starts here.',
        createdAt: DateTime.utc(2026, 12, 10),
        eventId: 'demo-0',
        media: 'assets/media/community.mp4',
      ),
      CommunityItem(
        id: 'reel-2',
        kind: 'reel',
        authorId: 'organizer-1',
        author: 'Alex Morgan',
        text:
            'Make room for ideas worth sharing. Meet the builders of tomorrow.',
        createdAt: DateTime.utc(2026, 12, 9),
        eventId: 'demo-1',
        media: 'assets/media/community.mp4',
      ),
    ];
  }

  Future<void> _write(List<CommunityItem> items) =>
      store.write('demo_community', items.map((e) => e.toJson()).toList());
  @override
  Future<List<CommunityItem>> list(String kind, {String? parentId}) async {
    _check();
    return List.unmodifiable(
      _all().where(
        (e) => e.kind == kind && (parentId == null || e.parentId == parentId),
      ),
    );
  }

  @override
  Future<CommunityItem> create(CommunityItem item) async {
    _check();
    final all = _all();
    if (all.any((e) => e.id == item.id)) {
      throw const ClientException('This record already exists.');
    }
    all.add(item);
    await _write(all);
    return item;
  }

  @override
  Future<CommunityItem> update(CommunityItem item) async {
    _check();
    final all = _all();
    final index = all.indexWhere((e) => e.id == item.id);
    if (index < 0) throw const NotFoundException();
    all[index] = item;
    await _write(all);
    return item;
  }
}
