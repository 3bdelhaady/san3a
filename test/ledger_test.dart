import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/ledger.dart';

void main() {
  group('commissionFor', () {
    test('0% gives no commission', () {
      expect(commissionFor(200, 0), 0);
    });
    test('percentage of price', () {
      expect(commissionFor(200, 10), 20);
      expect(commissionFor(155, 7.5), 11.63);
    });
  });

  group('splitOnlinePayment', () {
    test('no dues: commission taken, rest to craftsman', () {
      final s = splitOnlinePayment(
        price: 200,
        ratePercent: 10,
        outstandingDues: 0,
      );
      expect(s.duesCleared, 0);
      expect(s.commissionTaken, 20);
      expect(s.commissionLeftAsDue, 0);
      expect(s.payout, 180);
    });

    test('dues are cleared first, then commission', () {
      final s = splitOnlinePayment(
        price: 200,
        ratePercent: 10,
        outstandingDues: 50,
      );
      expect(s.duesCleared, 50);
      expect(s.commissionTaken, 20);
      expect(s.payout, 130);
    });

    test('0% commission still clears dues', () {
      final s = splitOnlinePayment(
        price: 100,
        ratePercent: 0,
        outstandingDues: 30,
      );
      expect(s.duesCleared, 30);
      expect(s.commissionTaken, 0);
      expect(s.payout, 70);
    });

    test(
      'payment smaller than dues: all goes to dues, commission stays due',
      () {
        final s = splitOnlinePayment(
          price: 100,
          ratePercent: 10,
          outstandingDues: 150,
        );
        expect(s.duesCleared, 100);
        expect(s.commissionTaken, 0);
        expect(s.commissionLeftAsDue, 10);
        expect(s.payout, 0);
      },
    );

    test('dues plus commission just above the price', () {
      final s = splitOnlinePayment(
        price: 100,
        ratePercent: 10,
        outstandingDues: 95,
      );
      expect(s.duesCleared, 95);
      expect(s.commissionTaken, 5);
      expect(s.commissionLeftAsDue, 5);
      expect(s.payout, 0);
    });
  });
}
