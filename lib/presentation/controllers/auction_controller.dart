import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/network/websocket_client.dart';
import '../../data/models/auction_item_model.dart';
import '../../data/models/auction_state_model.dart';
import 'providers.dart';

class AuctionController extends Notifier<AsyncValue<AuctionStateModel>> {
  StreamSubscription? _statusSubscription;
  StreamSubscription? _eventSubscription;
  Timer? _autoNextTimer;
  final _uuid = const Uuid();

  @override
  AsyncValue<AuctionStateModel> build() {
    ref.onDispose(() {
      _autoNextTimer?.cancel();
      _statusSubscription?.cancel();
      _eventSubscription?.cancel();
      ref.read(auctionRepositoryProvider).disconnect();
    });

    return const AsyncValue.loading();
  }

  /// Initialize auction controller & connect WebSocket (DevBadar GET /events/live entry point)
  Future<void> initialize() async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(auctionRepositoryProvider);
      final liveState = await repository.fetchLiveEvent();

      final initialState = liveState ??
          const AuctionStateModel(
            eventId: 0,
            eventName: 'Belum Ada Lelang Dimulai',
            eventStatus: 'waiting',
          );

      state = AsyncValue.data(initialState);
      await fetchServerConfig();

      // Connect to public channel 'live-display'
      await repository.connect('live-display');

      _statusSubscription = repository.connectionStatusStream.listen((status) {
        if (state.hasValue) {
          final isWsConnected = status == ConnectionStatus.connected;
          state = AsyncValue.data(state.value!.copyWith(
            connectionStatus: status,
            isSyncedWithDisplay: isWsConnected,
          ));

          // Full refresh + GET /config on WebSocket reconnection per backend spec
          if (isWsConnected) {
            fetchServerConfig();
            refreshEvent();
          }
        }
      });

      _eventSubscription = repository.eventStream.listen((event) {
        _handleServerBroadcastEvent(event);
      });

      // Load initial bid logs if an item is active
      if (initialState.currentItemId != null && initialState.eventId > 0) {
        _loadItemLogs(initialState.eventId, initialState.currentItemId!);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Full refresh from server (e.g. on WS reconnect or event state change)
  Future<void> refreshEvent() async {
    try {
      final freshState =
          await ref.read(auctionRepositoryProvider).fetchLiveEvent();
      if (freshState != null && state.hasValue) {
        final currentState = state.value!;
        state = AsyncValue.data(freshState.copyWith(
          connectionStatus: currentState.connectionStatus,
          isSyncedWithDisplay: currentState.connectionStatus == ConnectionStatus.connected,
        ));

        if (freshState.currentItemId != null && freshState.eventId > 0) {
          _loadItemLogs(freshState.eventId, freshState.currentItemId!);
        }
      }
    } catch (e) {
      debugPrint('Refresh event failed: $e');
    }
  }

  /// Fetch dynamic configuration (data.bid_increments & Reverb config) via GET /api/v1/config
  Future<void> fetchServerConfig() async {
    try {
      final configRes = await ref.read(apiClientProvider).getConfig();
      if (configRes['success'] == true && configRes['data'] != null) {
        final data = configRes['data'] as Map<String, dynamic>;
        if (data['bid_increments'] != null && data['bid_increments'] is List) {
          final increments = (data['bid_increments'] as List)
              .map((n) => (n as num).toInt())
              .toList();
          updateBidIncrements(increments);
        }
      }
    } catch (e) {
      debugPrint('Fetch server config failed: $e');
    }
  }

  /// Update bid_increments in state
  void updateBidIncrements(List<int> increments) {
    if (increments.isNotEmpty && state.hasValue) {
      state = AsyncValue.data(
          state.value!.copyWith(bidIncrements: increments));
    }
  }

  /// Load price logs for active item
  Future<void> _loadItemLogs(int eventId, int itemId) async {
    try {
      final logs = await ref
          .read(auctionRepositoryProvider)
          .fetchItemLogs(eventId, itemId);
      if (state.hasValue) {
        state = AsyncValue.data(state.value!.copyWith(bidHistory: logs));
      }
    } catch (_) {}
  }

  /// Handle server broadcasts from Reverb `live-display` channel in Real-Time (6 Events per DevBadar Spec)
  void _handleServerBroadcastEvent(Map<String, dynamic> event) {
    if (!state.hasValue) return;

    final eventName = event['event']?.toString() ?? '';
    final data = event['data'];
    final currentState = state.value!;

    debugPrint('Received Server Broadcast: $eventName');

    switch (eventName) {
      case 'fish.triggered':
        _autoNextTimer?.cancel();
        if (data != null && data['item'] != null) {
          final item = AuctionItemModel.fromJson(data['item'] as Map<String, dynamic>);

          if (currentState.eventStatus == 'waiting' || currentState.eventId == 0) {
            refreshEvent();
            return;
          }

          final updatedItems = currentState.items.map((i) => i.id == item.id ? item : i).toList();
          if (!updatedItems.any((i) => i.id == item.id)) {
            updatedItems.add(item);
          }

          state = AsyncValue.data(currentState.copyWith(
            items: updatedItems,
            currentItemId: item.id,
            eventStatus: 'live',
            bidHistory: const [], // Reset history for newly triggered item
          ));
          _loadItemLogs(currentState.eventId, item.id);
        } else {
          refreshEvent();
        }
        break;

      case 'price.updated':
        if (data != null && data['item'] != null) {
          final item = AuctionItemModel.fromJson(data['item'] as Map<String, dynamic>);
          final updatedItems = currentState.items.map((i) => i.id == item.id ? item : i).toList();

          state = AsyncValue.data(currentState.copyWith(
            items: updatedItems,
            isSyncedWithDisplay: true,
          ));
          _loadItemLogs(currentState.eventId, item.id);
        }
        break;

      case 'item.closed':
        if (data != null && data['item'] != null) {
          final item = AuctionItemModel.fromJson(data['item'] as Map<String, dynamic>);
          final updatedItems = currentState.items.map((i) => i.id == item.id ? item : i).toList();

          final updatedState = currentState.copyWith(items: updatedItems);
          final next = updatedState.nextItem;

          if (next != null && currentState.currentItemId == item.id) {
            state = AsyncValue.data(updatedState);
            triggerItem(next.id);
          } else {
            state = AsyncValue.data(updatedState.copyWith(
              currentItemId: next == null ? null : updatedState.currentItemId,
            ));
          }
        }
        break;

      case 'display.cleared':
        _autoNextTimer?.cancel();
        state = AsyncValue.data(currentState.copyWith(
          currentItemId: null,
          bidHistory: const [],
        ));
        break;

      case 'event.updated':
        if (data != null && data['event'] != null) {
          final incomingEventMap = data['event'] as Map<String, dynamic>;
          final incoming = AuctionStateModel.fromJson(incomingEventMap);

          if ((currentState.eventId == 0 || currentState.eventStatus == 'waiting') &&
              incoming.eventStatus == 'live') {
            state = AsyncValue.data(incoming.copyWith(
              connectionStatus: currentState.connectionStatus,
              isSyncedWithDisplay: true,
            ));
            if (incoming.currentItemId != null) {
              _loadItemLogs(incoming.eventId, incoming.currentItemId!);
            } else if (incoming.nextItem != null) {
              triggerItem(incoming.nextItem!.id);
            }
          } else if (incoming.eventId == currentState.eventId) {
            if (incoming.eventStatus != 'live') {
              _autoNextTimer?.cancel();
              state = AsyncValue.data(currentState.copyWith(
                eventStatus: 'waiting',
                currentItemId: null,
              ));
            } else {
              // Retain active item if available or transition to next
              final targetItemId = incoming.currentItemId ?? currentState.currentItemId;
              state = AsyncValue.data(incoming.copyWith(
                currentItemId: targetItemId,
                connectionStatus: currentState.connectionStatus,
                isSyncedWithDisplay: true,
              ));
              if (targetItemId != null) {
                _loadItemLogs(incoming.eventId, targetItemId);
              }
            }
          }
        } else {
          refreshEvent();
        }
        break;

      case 'event.deleted':
      case 'event.ended':
      case 'event.closed':
        _autoNextTimer?.cancel();
        final deletedId = (data is Map) ? (data['event_id'] ?? data['id']) : null;
        if (deletedId == null || deletedId == currentState.eventId) {
          state = AsyncValue.data(currentState.copyWith(
            currentItemId: null,
            eventStatus: 'waiting',
            bidHistory: const [],
          ));
        }
        break;
    }
  }

  /// Trigger navigation to neighbor or specific item (Server Owned with Optimistic UI & WS sync)
  Future<void> triggerItem(int targetItemId) async {
    _autoNextTimer?.cancel();
    if (!state.hasValue) return;
    final currentState = state.value!;
    if (currentState.eventId <= 0) return;

    // Optimistically update active item so mobile screen updates instantly
    state = AsyncValue.data(currentState.copyWith(
      currentItemId: targetItemId,
      eventStatus: 'live',
    ));
    _loadItemLogs(currentState.eventId, targetItemId);

    final success = await ref
        .read(triggerItemUseCaseProvider)
        .execute(currentState.eventId, targetItemId);

    if (success) {
      refreshEvent();
    } else {
      debugPrint('Failed to trigger item $targetItemId on server');
      refreshEvent();
    }
  }

  /// Place Bid via REST API
  Future<Map<String, dynamic>> placeBid(String bidderName, int amount) async {
    if (!state.hasValue || state.value!.currentItem == null) {
      return {'success': false, 'error': {'message': 'Belum ada ikan yang sedang tayang'}};
    }

    final currentState = state.value!;
    final currentItem = currentState.currentItem!;

    // Guard: Reject bid attempt if item is in review mode (sold or passed)
    if (currentItem.isClosed || !currentItem.isLive) {
      return {
        'success': false,
        'error': {
          'code': 'ITEM_NOT_LIVE',
          'message': 'Ikan ini tidak dalam status lelang aktif (${currentItem.statusLabel}).'
        }
      };
    }
    final previousState = currentState;
    final expectedPrice = currentItem.currentPrice;
    final idempotencyKey = _uuid.v4();

    // Optimistic UI update
    final optimisticItem = currentItem.copyWith(
      currentPrice: amount,
      currentBidderName: bidderName,
    );
    final optimisticItems = currentState.items.map((i) => i.id == currentItem.id ? optimisticItem : i).toList();
    state = AsyncValue.data(currentState.copyWith(items: optimisticItems));

    final placeBidUseCase = ref.read(placeBidUseCaseProvider);
    final res = await placeBidUseCase.execute(
      eventId: currentState.eventId,
      itemId: currentItem.id,
      price: amount,
      bidderName: bidderName,
      expectedPrice: expectedPrice,
      idempotencyKey: idempotencyKey,
    );

    if (res['success'] == true) {
      final broadcasted = res['broadcasted'] as bool? ?? true;
      if (!broadcasted) {
        state = AsyncValue.data(state.value!.copyWith(isSyncedWithDisplay: false));
      }
      return res;
    } else {
      // Handle server rejection (EVENT_NOT_LIVE, ITEM_NOT_LIVE, PRICE_CONFLICT)
      final errCode = res['code']?.toString() ?? res['error']?['code']?.toString() ?? '';
      if (errCode == 'PRICE_CONFLICT') {
        final realServerPrice = (res['meta']?['current_price'] as num?)?.toInt() ?? expectedPrice;
        final realItem = currentItem.copyWith(currentPrice: realServerPrice);
        final realItems = currentState.items.map((i) => i.id == currentItem.id ? realItem : i).toList();
        state = AsyncValue.data(currentState.copyWith(items: realItems));
      } else if (errCode == 'EVENT_NOT_LIVE' || errCode == 'ITEM_NOT_LIVE' || errCode == 'ITEM_ALREADY_CLOSED') {
        state = AsyncValue.data(previousState);
        refreshEvent();
      } else {
        state = AsyncValue.data(previousState);
      }
      return res;
    }
  }

  /// Undo last bid via REST API
  Future<Map<String, dynamic>> undoLastBid() async {
    if (!state.hasValue || state.value!.currentItem == null) {
      return {'success': false, 'error': {'message': 'Belum ada ikan yang sedang tayang'}};
    }

    final currentState = state.value!;
    final currentItem = currentState.currentItem!;

    if (currentItem.isClosed || !currentItem.isLive) {
      return {
        'success': false,
        'error': {
          'code': 'ITEM_NOT_LIVE',
          'message': 'Ikan ini tidak dalam status lelang aktif.'
        }
      };
    }

    final undoBidUseCase = ref.read(undoBidUseCaseProvider);
    final res = await undoBidUseCase.execute(
      eventId: currentState.eventId,
      itemId: currentItem.id,
      expectedPrice: currentItem.currentPrice,
    );

    if (res['success'] == true) {
      final broadcasted = res['broadcasted'] as bool? ?? true;
      if (!broadcasted) {
        state = AsyncValue.data(state.value!.copyWith(isSyncedWithDisplay: false));
      }
    } else {
      final errCode = res['code']?.toString() ?? res['error']?['code']?.toString() ?? '';
      if (errCode == 'EVENT_NOT_LIVE' || errCode == 'ITEM_NOT_LIVE') {
        refreshEvent();
      }
    }
    return res;
  }

  /// Close item (SOLD or PASSED) via REST API
  Future<Map<String, dynamic>> closeItem({
    required String status, // 'sold' or 'passed'
    String? winnerName,
    int? soldPrice,
  }) async {
    if (!state.hasValue || state.value!.currentItem == null) {
      return {'success': false, 'error': {'message': 'Belum ada ikan yang sedang tayang'}};
    }

    final currentState = state.value!;
    final currentItem = currentState.currentItem!;

    if (currentItem.isClosed || !currentItem.isLive) {
      return {
        'success': false,
        'error': {
          'code': 'ITEM_NOT_LIVE',
          'message': 'Ikan ini sudah ditutup (${currentItem.statusLabel}).'
        }
      };
    }

    // 1. Optimistically update item status in items[] roster
    final closedItem = currentItem.copyWith(
      status: status,
      winnerName: winnerName,
      soldPrice: soldPrice ?? currentItem.currentPrice,
    );
    final updatedItems = currentState.items
        .map((i) => i.id == currentItem.id ? closedItem : i)
        .toList();

    final updatedState = currentState.copyWith(items: updatedItems);
    state = AsyncValue.data(updatedState);

    final closeItemUseCase = ref.read(closeItemUseCaseProvider);
    final res = await closeItemUseCase.execute(
      eventId: currentState.eventId,
      itemId: currentItem.id,
      status: status,
      winnerName: winnerName,
      soldPrice: soldPrice,
      expectedPrice: currentItem.currentPrice,
    );

    if (res['success'] == true) {
      // 2. Immediately trigger next pending unclosed item if available
      final next = updatedState.nextPendingItem;
      if (next != null) {
        debugPrint('Item closed (${status.toUpperCase()}). Auto-triggering next pending item #${next.id} (${next.code})');
        triggerItem(next.id);
      } else {
        // All items closed -> set currentItemId = null (Auction Completed)
        state = AsyncValue.data(updatedState.copyWith(currentItemId: null));
      }
    } else {
      final errCode = res['code']?.toString() ?? res['error']?['code']?.toString() ?? '';
      if (errCode == 'EVENT_NOT_LIVE' || errCode == 'ITEM_NOT_LIVE') {
        refreshEvent();
      }
    }
    return res;
  }
}

final auctionControllerProvider =
    NotifierProvider<AuctionController, AsyncValue<AuctionStateModel>>(() {
  return AuctionController();
});
