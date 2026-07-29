import '../repositories/auction_repository.dart';

class PlaceBidUseCase {
  final AuctionRepository _repository;

  PlaceBidUseCase(this._repository);

  Future<Map<String, dynamic>> execute({
    required int eventId,
    required int itemId,
    required int price,
    String? bidderName,
    required int expectedPrice,
    required String idempotencyKey,
  }) async {
    if (bidderName == null || bidderName.trim().isEmpty) {
      return {
        'success': false,
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Paddle ID / Bidder Name is required.'
        }
      };
    }

    if (price <= expectedPrice) {
      return {
        'success': false,
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Bid amount must be greater than current price.'
        }
      };
    }

    return await _repository.placeBid(
      eventId: eventId,
      itemId: itemId,
      price: price,
      bidderName: bidderName.trim(),
      expectedPrice: expectedPrice,
      idempotencyKey: idempotencyKey,
    );
  }
}
