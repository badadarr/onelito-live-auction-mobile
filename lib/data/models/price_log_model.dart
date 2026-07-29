import 'package:equatable/equatable.dart';

class PriceLogModel extends Equatable {
  final int id;
  final int auctionItemId;
  final int price;
  final String? bidderName; // paddle number
  final String? note;
  final String? createdByName;
  final DateTime createdAt;

  const PriceLogModel({
    required this.id,
    required this.auctionItemId,
    required this.price,
    this.bidderName,
    this.note,
    this.createdByName,
    required this.createdAt,
  });

  factory PriceLogModel.fromJson(Map<String, dynamic> json) {
    return PriceLogModel(
      id: json['id'] as int? ?? 0,
      auctionItemId: json['auction_item_id'] as int? ?? 0,
      price: (json['price'] as num? ?? 0).toInt(),
      bidderName: json['bidder_name'] as String?,
      note: json['note'] as String?,
      createdByName: json['created_by_name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'auction_item_id': auctionItemId,
      'price': price,
      'bidder_name': bidderName,
      'note': note,
      'created_by_name': createdByName,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        auctionItemId,
        price,
        bidderName,
        note,
        createdByName,
        createdAt,
      ];
}
