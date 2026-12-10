import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/env.dart';
import '../domain/community_item.dart';
import '../domain/community_repository.dart';

class HttpCommunityRepository implements CommunityRepository {
  HttpCommunityRepository(this.api);
  final ApiClient api;
  String get _path => '${Env.backendPath}/community';
  CommunityItem _parse(dynamic json) {
    try {
      return CommunityItem.fromJson(json as Map<String, dynamic>);
    } on TypeError catch (error) {
      throw BadResponseException('Community field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Community date: $error');
    }
  }

  @override
  Future<List<CommunityItem>> list(String kind, {String? parentId}) async {
    final result = await api.send(
      'GET',
      _path,
      query: {'kind': kind, if (parentId != null) 'parentId': parentId},
    );
    if (result is! List) {
      throw const BadResponseException('Community: expected array.');
    }
    return List.unmodifiable(result.map(_parse));
  }

  @override
  Future<CommunityItem> create(CommunityItem item) async =>
      _parse(await api.send('POST', _path, body: item.toJson()));
  @override
  Future<CommunityItem> update(CommunityItem item) async =>
      _parse(await api.send('PUT', '$_path/${item.id}', body: item.toJson()));
}
