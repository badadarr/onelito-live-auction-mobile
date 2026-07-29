import '../repositories/auction_repository.dart';

class CloseItemUseCase {
  final AuctionRepository _repository;

  CloseItemUseCase(this._repository);

  Future<Map<String, dynamic>> execute({
    required int eventId,
    required int itemId,
    required String status, // 'sold' or 'passed'
    String? winnerName,
    int? soldPrice,
    required int expectedPrice,
  }) async {
    return await _repository.closeItem(
      eventId: eventId,
      itemId: itemId,
      status: status,
      winnerName: winnerName,
      soldPrice: soldPrice,
      expectedPrice: expectedPrice,
    );
  }
}
