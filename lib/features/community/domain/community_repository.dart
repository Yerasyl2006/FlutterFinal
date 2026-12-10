import 'community_item.dart';

abstract interface class CommunityRepository {
  Future<List<CommunityItem>> list(String kind, {String? parentId});
  Future<CommunityItem> create(CommunityItem item);
  Future<CommunityItem> update(CommunityItem item);
}
