import '../../core/network/websocket_client.dart';
import '../../data/models/auction_state_model.dart';
import '../../data/models/price_log_model.dart';

abstract class AuctionRepository {
  Stream<ConnectionStatus> get connectionStatusStream;
  Stream<Map<String, dynamic>> get eventStream;

  Future<void> connect(String channelName);
  Future<void> disconnect();

  /// GET /events/live — returns current running live session, or null if no session running
  Future<AuctionStateModel?> fetchLiveEvent();
  Future<AuctionStateModel> fetchEventDetail(int eventId);
  Future<bool> triggerItem(int eventId, int itemId);

  Future<Map<String, dynamic>> placeBid({
    required int eventId,
    required int itemId,
    required int price,
    String? bidderName,
    required int expectedPrice,
    required String idempotencyKey,
  });

  Future<Map<String, dynamic>> undoBid({
    required int eventId,
    required int itemId,
    required int expectedPrice,
  });

  Future<Map<String, dynamic>> closeItem({
    required int eventId,
    required int itemId,
    required String status,
    String? winnerName,
    int? soldPrice,
    required int expectedPrice,
  });

  Future<List<PriceLogModel>> fetchItemLogs(int eventId, int itemId);
}
