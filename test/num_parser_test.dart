import 'package:flutter_test/flutter_test.dart';
import 'package:live_auction_mobile/data/models/auction_item_model.dart';

void main() {
  test('AuctionItemModel safely parses integer and float prices (num.toInt())', () {
    final rawJsonWithFloats = {
      'id': 1,
      'auction_event_id': 100,
      'code': 'A-001',
      'variety': 'Kohaku',
      'size_cm': '55-58',
      'starting_price': 5000000.0, // float from DB decimal
      'bid_increment': 250000.0,
      'current_price': 5250000.50, // float with fraction
      'current_bidder_name': '42',
      'status': 'live',
      'status_label': 'Sedang Tayang',
      'photos': [
        {'url': 'http://192.168.1.10:8000/storage/koi1.jpg', 'is_primary': true}
      ]
    };

    final item = AuctionItemModel.fromJson(rawJsonWithFloats);

    expect(item.id, 1);
    expect(item.auctionEventId, 100);
    expect(item.code, 'A-001');
    expect(item.variety, 'Kohaku');
    expect(item.sizeCm, '55-58');
    expect(item.startingPrice, 5000000);
    expect(item.bidIncrement, 250000);
    expect(item.currentPrice, 5250000);
    expect(item.currentBidderName, '42');
    expect(item.isLive, isTrue);
    expect(item.primaryPhotoUrl, 'http://192.168.1.10:8000/storage/koi1.jpg');
  });
}
