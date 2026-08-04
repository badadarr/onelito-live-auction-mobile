import 'package:flutter_test/flutter_test.dart';
import 'package:live_auction_mobile/domain/usecases/place_bid_usecase.dart';
import 'package:live_auction_mobile/domain/repositories/auction_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockAuctionRepository extends Mock implements AuctionRepository {}

void main() {
  late MockAuctionRepository mockRepository;
  late PlaceBidUseCase useCase;

  setUp(() {
    mockRepository = MockAuctionRepository();
    useCase = PlaceBidUseCase(mockRepository);
  });

  test('Accepts quick increment bid with empty bidder name', () async {
    when(() => mockRepository.placeBid(
          eventId: any(named: 'eventId'),
          itemId: any(named: 'itemId'),
          price: any(named: 'price'),
          bidderName: any(named: 'bidderName'),
          expectedPrice: any(named: 'expectedPrice'),
          idempotencyKey: any(named: 'idempotencyKey'),
        )).thenAnswer((_) async => {'success': true, 'broadcasted': true});

    final result = await useCase.execute(
      eventId: 1,
      itemId: 101,
      price: 1000,
      bidderName: '',
      expectedPrice: 500,
      idempotencyKey: 'test-uuid-1',
    );
    expect(result['success'], isTrue);
    verify(() => mockRepository.placeBid(
          eventId: 1,
          itemId: 101,
          price: 1000,
          bidderName: '',
          expectedPrice: 500,
          idempotencyKey: 'test-uuid-1',
        )).called(1);
  });

  test('Rejects bid lower than or equal to expected price', () async {
    final result = await useCase.execute(
      eventId: 1,
      itemId: 101,
      price: 500,
      bidderName: '42',
      expectedPrice: 500,
      idempotencyKey: 'test-uuid-2',
    );
    expect(result['success'], isFalse);
    expect(result['error']['code'], 'VALIDATION_ERROR');
  });

  test('Accepts valid bid and calls repository', () async {
    when(() => mockRepository.placeBid(
          eventId: any(named: 'eventId'),
          itemId: any(named: 'itemId'),
          price: any(named: 'price'),
          bidderName: any(named: 'bidderName'),
          expectedPrice: any(named: 'expectedPrice'),
          idempotencyKey: any(named: 'idempotencyKey'),
        )).thenAnswer((_) async => {'success': true, 'broadcasted': true});

    final result = await useCase.execute(
      eventId: 1,
      itemId: 101,
      price: 600,
      bidderName: '42',
      expectedPrice: 500,
      idempotencyKey: 'test-uuid-3',
    );
    expect(result['success'], isTrue);

    verify(() => mockRepository.placeBid(
          eventId: 1,
          itemId: 101,
          price: 600,
          bidderName: '42',
          expectedPrice: 500,
          idempotencyKey: 'test-uuid-3',
        )).called(1);
  });
}
