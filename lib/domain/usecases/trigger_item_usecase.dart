import '../repositories/auction_repository.dart';

class TriggerItemUseCase {
  final AuctionRepository _repository;

  TriggerItemUseCase(this._repository);

  Future<bool> execute(int eventId, int itemId) async {
    return await _repository.triggerItem(eventId, itemId);
  }
}
