import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/parsed_transaction.dart';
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
      final cleanBody = _convertPersianNumbers(body);
      
      final isDeposit = cleanBody.contains('واریز پول') || cleanBody.contains('به حساب شما نشست');
      final isWithdrawal = cleanBody.contains('برداشت پول') || cleanBody.contains('از حساب شما پرید');

      if (!isDeposit && !isWithdrawal) return null;

      // Amount regex - make it more flexible with spaces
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
      
      return ParsedTransaction(
        amount: amount,
        type: isDeposit ? TransactionType.income : TransactionType.expense,
        balanceAfter: balanceAfter,
        occurredAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Parser error: $e');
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
