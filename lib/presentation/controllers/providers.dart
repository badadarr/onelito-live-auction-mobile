import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/network/server_validator.dart';
import '../../core/network/websocket_client.dart';
import '../../data/repositories/auction_repository_impl.dart';
import '../../domain/repositories/auction_repository.dart';
import '../../domain/usecases/close_item_usecase.dart';
import '../../domain/usecases/place_bid_usecase.dart';
import '../../domain/usecases/trigger_item_usecase.dart';
import '../../domain/usecases/undo_bid_usecase.dart';

// Network Core
final webSocketClientProvider = Provider<AuctionWebSocket>((ref) {
  return ReverbAuctionWebSocket();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final serverValidatorProvider = Provider<ServerValidator>((ref) {
  return ServerValidator();
});

// Repositories
final auctionRepositoryProvider = Provider<AuctionRepository>((ref) {
  return AuctionRepositoryImpl(
    ref.read(apiClientProvider),
    ref.read(webSocketClientProvider),
  );
});


// Use Cases
final placeBidUseCaseProvider = Provider<PlaceBidUseCase>((ref) {
  return PlaceBidUseCase(ref.read(auctionRepositoryProvider));
});

final undoBidUseCaseProvider = Provider<UndoBidUseCase>((ref) {
  return UndoBidUseCase(ref.read(auctionRepositoryProvider));
});

final closeItemUseCaseProvider = Provider<CloseItemUseCase>((ref) {
  return CloseItemUseCase(ref.read(auctionRepositoryProvider));
});

final triggerItemUseCaseProvider = Provider<TriggerItemUseCase>((ref) {
  return TriggerItemUseCase(ref.read(auctionRepositoryProvider));
});
