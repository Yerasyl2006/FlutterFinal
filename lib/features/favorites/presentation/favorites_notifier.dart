import '../../../core/api/api_exception.dart';
import '../../../core/state/feature_notifier.dart';
import '../../catalogue/domain/event.dart';
import '../domain/favorites_repository.dart';

class FavoritesNotifier extends FeatureNotifier {
  FavoritesNotifier(this.repository, this.userId);
  final FavoritesRepository repository;
  final String userId;
  List<Event> saved = const [], liked = const [];
  final Set<String> _savingIds = <String>{};
  final Set<String> _likingIds = <String>{};

  bool isSaved(Event e) => saved.any((v) => v.id == e.id);
  bool isLiked(Event e) => liked.any((v) => v.id == e.id);
  bool isSaving(String eventId) => _savingIds.contains(eventId);
  bool isLiking(String eventId) => _likingIds.contains(eventId);

  Future<bool> load() => run(() async {
    saved = await repository.list(userId, 'saves');
    liked = await repository.list(userId, 'likes');
  });

  Future<bool> toggle(Event event, {bool like = false}) async {
    if (isDisposed) return false;
    final pending = like ? _likingIds : _savingIds;
    if (pending.contains(event.id)) return false;

    final previous = like ? liked : saved;
    final already = previous.any((item) => item.id == event.id);
    final optimistic = List<Event>.unmodifiable(
      already
          ? previous.where((item) => item.id != event.id)
          : [event, ...previous],
    );

    pending.add(event.id);
    if (like) {
      liked = optimistic;
    } else {
      saved = optimistic;
    }
    error = null;
    emit();

    try {
      await repository.toggle(userId, event, like ? 'likes' : 'saves');
      final fresh = await repository.list(userId, like ? 'likes' : 'saves');
      if (isDisposed) return false;
      if (like) {
        liked = fresh;
      } else {
        saved = fresh;
      }
      return true;
    } on ApiException catch (failure) {
      if (!isDisposed) {
        if (like) {
          liked = previous;
        } else {
          saved = previous;
        }
        error = failure;
      }
      return false;
    } catch (_) {
      if (!isDisposed) {
        if (like) {
          liked = previous;
        } else {
          saved = previous;
        }
        error = const BadResponseException('Unexpected operation failure.');
      }
      return false;
    } finally {
      pending.remove(event.id);
      emit();
    }
  }
}
