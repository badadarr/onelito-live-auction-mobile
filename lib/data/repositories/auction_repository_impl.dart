import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';
import '../../core/network/websocket_client.dart';
import '../../domain/repositories/auction_repository.dart';
import '../models/auction_state_model.dart';
import '../models/price_log_model.dart';

class AuctionRepositoryImpl implements AuctionRepository {
  final ApiClient _apiClient;
  final AuctionWebSocket _webSocket;

  AuctionRepositoryImpl(this._apiClient, this._webSocket);


  @override
  Stream<ConnectionStatus> get connectionStatusStream =>
      _webSocket.connectionStatusStream;


  @override
  Stream<Map<String, dynamic>> get eventStream => _webSocket.eventStream;

  @override
  Future<void> connect(String channelName) async {
    await _webSocket.connect(channelName);
  }

  @override
  Future<void> disconnect() async {
    await _webSocket.disconnect();
  }

  @override
  Future<AuctionStateModel?> fetchLiveEvent() async {
    try {
      final res = await _apiClient.getLiveEvent();
      if (res['success'] == true && res['data'] != null) {
        return AuctionStateModel.fromJson(res['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('Failed to fetch live event: $e');
    }
    return null;
  }

  @override
  Future<AuctionStateModel> fetchEventDetail(int eventId) async {
    final res = await _apiClient.getEventDetail(eventId);
    if (res['success'] == true && res['data'] != null) {
      return AuctionStateModel.fromJson(res['data'] as Map<String, dynamic>);
    }
    throw Exception(res['error']?['message'] ?? 'Failed to fetch event detail');
  }

  @override
  Future<bool> triggerItem(int eventId, int itemId) async {
    try {
      final res = await _apiClient.triggerItem(eventId, itemId);
      return res['success'] == true;
    } catch (e) {
      debugPrint('Trigger item failed: $e');
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> placeBid({
    required int eventId,
    required int itemId,
    required int price,
    String? bidderName,
    required int expectedPrice,
    required String idempotencyKey,
  }) async {
    try {
      return await _apiClient.placeBid(
        eventId: eventId,
        itemId: itemId,
        price: price,
        bidderName: bidderName,
        expectedPrice: expectedPrice,
        idempotencyKey: idempotencyKey,
      );
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        return e.response!.data as Map<String, dynamic>;
      }
      return {'success': false, 'error': {'code': 'NETWORK_ERROR', 'message': e.toString()}};
    } catch (e) {
      debugPrint('Place bid API failed: $e');
      return {'success': false, 'error': {'code': 'NETWORK_ERROR', 'message': e.toString()}};
    }
  }

  @override
  Future<Map<String, dynamic>> undoBid({
    required int eventId,
    required int itemId,
    required int expectedPrice,
  }) async {
    try {
      return await _apiClient.undoBid(
        eventId: eventId,
        itemId: itemId,
        expectedPrice: expectedPrice,
      );
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        return e.response!.data as Map<String, dynamic>;
      }
      return {'success': false, 'error': {'code': 'NETWORK_ERROR', 'message': e.toString()}};
    } catch (e) {
      debugPrint('Undo bid API failed: $e');
      return {'success': false, 'error': {'code': 'NETWORK_ERROR', 'message': e.toString()}};
    }
  }

  @override
  Future<Map<String, dynamic>> closeItem({
    required int eventId,
    required int itemId,
    required String status,
    String? winnerName,
    int? soldPrice,
    required int expectedPrice,
  }) async {
    try {
      return await _apiClient.closeItem(
        eventId: eventId,
        itemId: itemId,
        status: status,
        winnerName: winnerName,
        expectedPrice: expectedPrice,
      );
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        return e.response!.data as Map<String, dynamic>;
      }
      return {'success': false, 'error': {'code': 'NETWORK_ERROR', 'message': e.toString()}};
    } catch (e) {
      debugPrint('Close item API failed: $e');
      return {'success': false, 'error': {'code': 'NETWORK_ERROR', 'message': e.toString()}};
    }
  }

  @override
  Future<List<PriceLogModel>> fetchItemLogs(int eventId, int itemId) async {
    try {
      final res = await _apiClient.getItemLogs(eventId, itemId);
      if (res['success'] == true && res['data'] is List) {
        final list = res['data'] as List;
        return list
            .map((l) => PriceLogModel.fromJson(l as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('Failed to fetch item logs: $e');
    }
    return [];
  }
}
