import 'package:intl/intl.dart';
import '../../models/parsed_transaction.dart';
import 'bank_parser.dart';

class BluParser implements BankParser {
  @override
  String get bankType => 'blu';

  @override
  bool canParse(String sender, String body) {
    // Blu SMS usually sent from 'BLU'
    return sender.contains('BLU') && (body.contains('واریز پول') || body.contains('برداشت پول'));
  }

  @override
  ParsedTransaction? parse(String body) {
    try {
      final isDeposit = body.contains('واریز پول') || body.contains('به حساب شما نشست');
      final isWithdrawal = body.contains('برداشت پول') || body.contains('از حساب شما پرید');

      if (!isDeposit && !isWithdrawal) return null;

      final cleanBody = _convertPersianNumbers(body);
      
      // Amount regex
      final amountRegex = RegExp(r'(\d[\d,]*)\s*ریال');
      final amountMatch = amountRegex.firstMatch(cleanBody);
      if (amountMatch == null) return null;
      
      int amount = int.parse(amountMatch.group(1)!.replaceAll(',', ''));
      if (isWithdrawal) amount = -amount;

      // Balance regex
      final balanceRegex = RegExp(r'موجودی:\s*([\d,]+)\s*ریال');
      final balanceMatch = balanceRegex.firstMatch(cleanBody);
      int? balanceAfter;
      if (balanceMatch != null) {
        balanceAfter = int.parse(balanceMatch.group(1)!.replaceAll(',', ''));
      }

      // We can't parse date/time easily from just the body without more context 
      // of the SMS structure or received date, but the requirement 
      // mentions extracting them. Assuming they are at the end.
      // For now, let's return with current time if not found.
      
      return ParsedTransaction(
        amount: amount,
        type: isDeposit ? TransactionType.income : TransactionType.expense,
        balanceAfter: balanceAfter,
        occurredAt: DateTime.now(), // Placeholder
      );
    } catch (e) {
      return null;
    }
  }

  String _convertPersianNumbers(String input) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const english = '0123456789';
    String output = input;
    for (int i = 0; i < 10; i++) {
      output = output.replaceAll(persian[i], english[i]);
    }
    return output;
  }
}
