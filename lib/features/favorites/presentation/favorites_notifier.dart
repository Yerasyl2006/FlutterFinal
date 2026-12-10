import '../../../core/state/feature_notifier.dart';
import '../../catalogue/domain/event.dart';
import '../domain/favorites_repository.dart';

class FavoritesNotifier extends FeatureNotifier {
  FavoritesNotifier(this.repository, this.userId);
  final FavoritesRepository repository;
  final String userId;
  List<Event> saved = const [], liked = const [];
  bool isSaved(Event e) => saved.any((v) => v.id == e.id);
  bool isLiked(Event e) => liked.any((v) => v.id == e.id);
  Future<bool> load() => run(() async {
    saved = await repository.list(userId, 'saves');
    liked = await repository.list(userId, 'likes');
  });
  Future<bool> toggle(Event event, {bool like = false}) => run(() async {
    await repository.toggle(userId, event, like ? 'likes' : 'saves');
    saved = await repository.list(userId, 'saves');
    liked = await repository.list(userId, 'likes');
  });
}
