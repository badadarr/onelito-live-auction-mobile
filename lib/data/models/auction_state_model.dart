import 'package:equatable/equatable.dart';
import '../../core/network/websocket_client.dart';
import 'auction_item_model.dart';
import 'price_log_model.dart';

class AuctionStateModel extends Equatable {
  final int eventId;
  final String eventName;
  final String eventStatus; // draft | scheduled | live | closed | waiting
  final List<AuctionItemModel> items; // ordered display_order
  final int? currentItemId; // SERVER SOURCE OF TRUTH
  final List<PriceLogModel> bidHistory;
  final List<int> bidIncrements;
  final ConnectionStatus connectionStatus;
  final bool isSyncedWithDisplay; // false if broadcasted: false from server

  const AuctionStateModel({
    required this.eventId,
    this.eventName = '',
    this.eventStatus = 'draft',
    this.items = const [],
    this.currentItemId,
    this.bidHistory = const [],
    this.bidIncrements = const [100000, 500000, 1000000],
    this.connectionStatus = ConnectionStatus.disconnected,
    this.isSyncedWithDisplay = true,
  });

  factory AuctionStateModel.fromJson(Map<String, dynamic> json) {
    final itemsList = (json['items'] as List?)
            ?.map((i) => AuctionItemModel.fromJson(i as Map<String, dynamic>))
            .toList() ??
        [];

    final increments = (json['bid_increments'] as List?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        const [100000, 500000, 1000000];

    return AuctionStateModel(
      eventId: json['id'] as int? ?? 0,
      eventName: json['name'] as String? ?? 'Sesi Lelang Live',
      eventStatus: json['status'] as String? ?? 'live',
      items: itemsList,
      currentItemId: json['current_auction_item_id'] as int?,
      bidIncrements: increments.isNotEmpty ? increments : const [100000, 500000, 1000000],
    );
  }

  /// Derived getter for active item from server source of truth (currentItemId)
  AuctionItemModel? get currentItem => currentItemId == null
      ? null
      : items.where((i) => i.id == currentItemId).firstOrNull;

  int get _idx => currentItemId == null
      ? -1
      : items.indexWhere((i) => i.id == currentItemId);

  /// Previous neighbor item for trigger navigation (allows reviewing closed items)
  AuctionItemModel? get prevItem {
    if (items.isEmpty) return null;
    final startIndex = _idx < 0 ? items.length : _idx;
    if (startIndex - 1 >= 0 && startIndex - 1 < items.length) {
      return items[startIndex - 1];
    }
    return null;
  }

  /// Next neighbor item for trigger navigation (allows reviewing closed items)
  AuctionItemModel? get nextItem {
    if (items.isEmpty) return null;
    final startIndex = _idx < 0 ? -1 : _idx;
    if (startIndex + 1 >= 0 && startIndex + 1 < items.length) {
      return items[startIndex + 1];
    }
    return null;
  }

  /// Next unclosed pending item for auto-transition after closing an item
  AuctionItemModel? get nextPendingItem {
    if (items.isEmpty) return null;
    final startIndex = _idx < 0 ? -1 : _idx;
    for (int i = startIndex + 1; i < items.length; i++) {
      if (!items[i].isClosed) {
        return items[i];
      }
    }
    return null;
  }

  bool get isEventLive => eventStatus == 'live';

  AuctionStateModel copyWith({
    int? eventId,
    String? eventName,
    String? eventStatus,
    List<AuctionItemModel>? items,
    int? currentItemId,
    List<PriceLogModel>? bidHistory,
    List<int>? bidIncrements,
    ConnectionStatus? connectionStatus,
    bool? isSyncedWithDisplay,
  }) {
    return AuctionStateModel(
      eventId: eventId ?? this.eventId,
      eventName: eventName ?? this.eventName,
      eventStatus: eventStatus ?? this.eventStatus,
      items: items ?? this.items,
      currentItemId: currentItemId ?? this.currentItemId,
      bidHistory: bidHistory ?? this.bidHistory,
      bidIncrements: bidIncrements ?? this.bidIncrements,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      isSyncedWithDisplay: isSyncedWithDisplay ?? this.isSyncedWithDisplay,
    );
  }

  @override
  List<Object?> get props => [
        eventId,
        eventName,
        eventStatus,
        items,
        currentItemId,
        bidHistory,
        bidIncrements,
        connectionStatus,
        isSyncedWithDisplay,
      ];
}
