enum TransactionType { income, expense, transfer, transferIn, transferOut }

class ParsedTransaction {
  final int amount;
  final TransactionType type;
  final int? balanceAfter;
  final DateTime? occurredAt;

  ParsedTransaction({
    required this.amount,
    required this.type,
    this.balanceAfter,
    this.occurredAt,
  });
}
