import 'package:flutter_test/flutter_test.dart';
import 'package:live_auction_mobile/data/models/auction_item_model.dart';
import 'package:live_auction_mobile/data/models/auction_state_model.dart';
import 'package:live_auction_mobile/data/models/price_log_model.dart';

void main() {
  test('AuctionStateModel derives currentItem from currentItemId correctly', () {
    const item1 = AuctionItemModel(
      id: 1,
      auctionEventId: 10,
      code: 'A-001',
      variety: 'Kohaku',
      startingPrice: 5000000,
      bidIncrement: 250000,
      currentPrice: 5000000,
      status: 'live',
      statusLabel: 'Sedang Tayang',
    );

    const item2 = AuctionItemModel(
      id: 2,
      auctionEventId: 10,
      code: 'A-002',
      variety: 'Sanke',
      startingPrice: 3000000,
      bidIncrement: 200000,
      currentPrice: 3000000,
      status: 'pending',
      statusLabel: 'Menunggu',
    );

    var state = const AuctionStateModel(
      eventId: 10,
      eventName: 'Demo Auction Event',
      eventStatus: 'live',
      items: [item1, item2],
      currentItemId: 1,
    );

    expect(state.currentItem, item1);
    expect(state.prevItem, isNull);
    expect(state.nextItem, item2);

    state = state.copyWith(currentItemId: 2);
    expect(state.currentItem, item2);
    expect(state.prevItem, item1);
    expect(state.nextItem, isNull);
  });

  test('PriceLogModel parses server JSON payload correctly', () {
    final json = {
      'id': 101,
      'auction_item_id': 1,
      'price': 5250000.0, // Server decimal(15,2) float in JSON
      'bidder_name': '42',
      'note': 'Place bid',
      'created_at': '2026-07-28T12:00:00Z',
    };

    final log = PriceLogModel.fromJson(json);
    expect(log.id, 101);
    expect(log.auctionItemId, 1);
    expect(log.price, 5250000);
    expect(log.bidderName, '42');
  });
}
