import 'package:flutter/services.dart';
import '../../community/domain/community_item.dart';

abstract final class LocalReelsLoader {
  static const directoryPrefix = 'assets/reels/videos/';

  static Future<List<CommunityItem>> discover() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final paths =
          manifest
              .listAssets()
              .where(
                (key) =>
                    key.startsWith(directoryPrefix) &&
                    key.toLowerCase().endsWith('.mp4'),
              )
              .toList()
            ..sort(_comparePaths);

      return List<CommunityItem>.unmodifiable([
        for (var i = 0; i < paths.length; i++)
          _toCommunityItem(paths[i], index: i),
      ]);
    } catch (_) {
      return const [];
    }
  }

  static CommunityItem _toCommunityItem(String path, {required int index}) {
    final fileName = path.split('/').last;
    final stem = fileName.replaceAll(
      RegExp(r'\.mp4$', caseSensitive: false),
      '',
    );
    return CommunityItem(
      id: 'local-video-$stem-$index',
      kind: 'reel',
      authorId: 'local-reel-creator',
      author: 'Qadam Reels',
      text: 'Highlight clip #$stem from your local gallery.',
      createdAt: DateTime.utc(2026, 12, 11).add(Duration(minutes: index)),
      media: path,
    );
  }

  static int _comparePaths(String a, String b) {
    final nameA = a.split('/').last;
    final nameB = b.split('/').last;
    final numA = int.tryParse(nameA.split('.').first);
    final numB = int.tryParse(nameB.split('.').first);
    if (numA != null && numB != null) return numA.compareTo(numB);
    return nameA.compareTo(nameB);
  }
}
