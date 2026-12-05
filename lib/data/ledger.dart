/// Money rules in one place, free of Flutter and of storage, so they can be
/// unit tested and later moved to the backend unchanged.
///
/// Rules (see docs/decisions.md):
///  * The commission is a percentage of the job price set by the admin (0% at
///    the start).
///  * Cash job: the craftsman gets the cash from the customer. The commission
///    is recorded as a due on the craftsman's account.
///  * Online job: the commission is taken immediately from the payment, and
///    outstanding dues are cleared first.
library;

double round2(double v) => (v * 100).roundToDouble() / 100;

/// Commission for one job.
double commissionFor(double price, double ratePercent) =>
    round2(price * ratePercent / 100);

/// Result of splitting one online payment.
class OnlineSplit {
  const OnlineSplit({
    required this.duesCleared,
    required this.commissionTaken,
    required this.commissionLeftAsDue,
    required this.payout,
  });

  /// Old dues taken from this payment.
  final double duesCleared;

  /// Commission of this job taken from this payment.
  final double commissionTaken;

  /// Commission that did not fit in the payment. Becomes a new due.
  final double commissionLeftAsDue;

  /// What the craftsman receives.
  final double payout;
}

/// Splits an online payment. Order: dues first, then this job's commission,
/// the rest goes to the craftsman. If the payment is too small to cover both,
/// the uncovered part of the commission stays as a due.
OnlineSplit splitOnlinePayment({
  required double price,
  required double ratePercent,
  required double outstandingDues,
}) {
  var remaining = price;
  final duesCleared = round2(
    outstandingDues < remaining ? outstandingDues : remaining,
  );
  remaining = round2(remaining - duesCleared);

  final commission = commissionFor(price, ratePercent);
  final taken = round2(commission < remaining ? commission : remaining);
  remaining = round2(remaining - taken);

  return OnlineSplit(
    duesCleared: duesCleared,
    commissionTaken: taken,
    commissionLeftAsDue: round2(commission - taken),
    payout: remaining,
  );
}

String formatMoney(double v) {
  final whole = v == v.roundToDouble();
  return whole ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
