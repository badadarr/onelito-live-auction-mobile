class AuctionConfig {
  static const List<int> defaultIncrements = [
    10000,
    20000,
    50000,
    100000,
  ];

  static const int maxBidHistory = 10;
  static const Duration optimisticUiLatency = Duration(milliseconds: 50);
}
