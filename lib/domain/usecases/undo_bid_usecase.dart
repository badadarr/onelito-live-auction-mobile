import '../repositories/auction_repository.dart';

class UndoBidUseCase {
  final AuctionRepository _repository;

  UndoBidUseCase(this._repository);

  Future<Map<String, dynamic>> execute({
    required int eventId,
    required int itemId,
    required int expectedPrice,
  }) async {
    return await _repository.undoBid(
      eventId: eventId,
      itemId: itemId,
      expectedPrice: expectedPrice,
    );
  }
}
