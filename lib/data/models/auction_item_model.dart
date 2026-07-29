import 'package:equatable/equatable.dart';

class PhotoModel extends Equatable {
  final String url;
  final bool isPrimary;

  const PhotoModel({
    required this.url,
    required this.isPrimary,
  });

  factory PhotoModel.fromJson(Map<String, dynamic> json) {
    return PhotoModel(
      url: json['url'] as String? ?? '',
      isPrimary: json['is_primary'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'is_primary': isPrimary,
    };
  }

  @override
  List<Object?> get props => [url, isPrimary];
}

class AuctionItemModel extends Equatable {
  final int id; // auction_item_id (integer)
  final int auctionEventId;
  final String code;
  final String variety;
  final String? breeder;
  final String? bloodline;
  final String? sex;
  final String? sexLabel;
  final String? sizeCm; // string (e.g. "55" or "55-58")
  final String? description;
  final String? videoUrl;
  final int startingPrice;
  final int bidIncrement;
  final int currentPrice;
  final String? currentBidderName;
  final String status; // pending, live, sold, passed, cancelled
  final String statusLabel;
  final int? soldPrice;
  final String? winnerName;
  final List<PhotoModel> photos;

  const AuctionItemModel({
    required this.id,
    required this.auctionEventId,
    required this.code,
    required this.variety,
    this.breeder,
    this.bloodline,
    this.sex,
    this.sexLabel,
    this.sizeCm,
    this.description,
    this.videoUrl,
    required this.startingPrice,
    required this.bidIncrement,
    required this.currentPrice,
    this.currentBidderName,
    required this.status,
    required this.statusLabel,
    this.soldPrice,
    this.winnerName,
    this.photos = const [],
  });

  factory AuctionItemModel.fromJson(Map<String, dynamic> json) {
    final photoList = (json['photos'] as List?)
            ?.map((p) => PhotoModel.fromJson(p as Map<String, dynamic>))
            .toList() ??
        [];

    return AuctionItemModel(
      id: json['id'] as int,
      auctionEventId: json['auction_event_id'] as int? ?? 0,
      code: json['code'] as String? ?? '',
      variety: json['variety'] as String? ?? '',
      breeder: json['breeder'] as String?,
      bloodline: json['bloodline'] as String?,
      sex: json['sex'] as String?,
      sexLabel: json['sex_label'] as String?,
      sizeCm: json['size_cm']?.toString(),
      description: json['description'] as String?,
      videoUrl: json['video_url'] as String?,
      // Wajib (as num).toInt() sesuai spesifikasi DevBadar
      startingPrice: (json['starting_price'] as num? ?? 0).toInt(),
      bidIncrement: (json['bid_increment'] as num? ?? 0).toInt(),
      currentPrice: (json['current_price'] as num? ?? 0).toInt(),
      currentBidderName: json['current_bidder_name'] as String?,
      status: json['status'] as String? ?? 'pending',
      statusLabel: json['status_label'] as String? ?? 'Menunggu',
      soldPrice: (json['sold_price'] as num?)?.toInt(),
      winnerName: json['winner_name'] as String?,
      photos: photoList,
    );
  }

  String? get primaryPhotoUrl {
    if (photos.isEmpty) return null;
    return photos.firstWhere((p) => p.isPrimary, orElse: () => photos.first).url;
  }

  bool get isLive => status == 'live';
  bool get isSold => status == 'sold';
  bool get isPassed => status == 'passed';
  bool get isClosed => isSold || isPassed;

  AuctionItemModel copyWith({
    int? id,
    int? auctionEventId,
    String? code,
    String? variety,
    String? breeder,
    String? bloodline,
    String? sex,
    String? sexLabel,
    String? sizeCm,
    String? description,
    String? videoUrl,
    int? startingPrice,
    int? bidIncrement,
    int? currentPrice,
    String? currentBidderName,
    String? status,
    String? statusLabel,
    int? soldPrice,
    String? winnerName,
    List<PhotoModel>? photos,
  }) {
    return AuctionItemModel(
      id: id ?? this.id,
      auctionEventId: auctionEventId ?? this.auctionEventId,
      code: code ?? this.code,
      variety: variety ?? this.variety,
      breeder: breeder ?? this.breeder,
      bloodline: bloodline ?? this.bloodline,
      sex: sex ?? this.sex,
      sexLabel: sexLabel ?? this.sexLabel,
      sizeCm: sizeCm ?? this.sizeCm,
      description: description ?? this.description,
      videoUrl: videoUrl ?? this.videoUrl,
      startingPrice: startingPrice ?? this.startingPrice,
      bidIncrement: bidIncrement ?? this.bidIncrement,
      currentPrice: currentPrice ?? this.currentPrice,
      currentBidderName: currentBidderName ?? this.currentBidderName,
      status: status ?? this.status,
      statusLabel: statusLabel ?? this.statusLabel,
      soldPrice: soldPrice ?? this.soldPrice,
      winnerName: winnerName ?? this.winnerName,
      photos: photos ?? this.photos,
    );
  }

  @override
  List<Object?> get props => [
        id,
        auctionEventId,
        code,
        variety,
        breeder,
        bloodline,
        sex,
        sexLabel,
        sizeCm,
        description,
        videoUrl,
        startingPrice,
        bidIncrement,
        currentPrice,
        currentBidderName,
        status,
        statusLabel,
        soldPrice,
        winnerName,
        photos,
      ];
}
