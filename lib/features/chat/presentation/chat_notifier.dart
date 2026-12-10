import '../../../core/api/api_exception.dart';
import '../../../core/state/feature_notifier.dart';
import '../../community/domain/community_item.dart';
import '../../community/domain/community_repository.dart';
import '../../registration/domain/registration_repository.dart';

class ChatNotifier extends FeatureNotifier {
  ChatNotifier(this.repository, this.registrations, this.userId, this.eventId);
  final CommunityRepository repository;
  final RegistrationRepository registrations;
  final String userId, eventId;
  List<CommunityItem> items = const [];
  Future<bool> load() => run(() async {
    final tickets = await registrations.list(userId);
    if (!tickets.any((r) => r.eventId == eventId)) {
      throw const ClientException('Register for this event to join the group.');
    }
    items = await repository.list('message', parentId: eventId);
  });
}
