import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../models/parsed_transaction.dart';
import 'bank_parser.dart';

class BluParser implements BankParser {
  @override
  String get bankType => 'blu';

  @override
  bool canParse(String sender, String body) {
    final lowerSender = sender.toLowerCase();
    final lowerBody = body.toLowerCase();
    // Blu SMS usually sent from 'BLU' or 'بلو'
    final isBlu = lowerSender.contains('blu') || lowerSender.contains('بلو') || lowerBody.contains('بلو');
    final isFinancial = lowerBody.contains('واریز') || lowerBody.contains('برداشت');
    
    if (!isBlu || !isFinancial) {
      debugPrint('BluParser: canParse failed. Sender: $sender, Body: $body');
    }
    return isBlu && isFinancial;
  }

  @override
  ParsedTransaction? parse(String body) {
    try {
      final cleanBody = _convertPersianNumbers(body);
      
      final isDeposit = cleanBody.contains('واریز');
      final isWithdrawal = cleanBody.contains('برداشت');

      if (!isDeposit && !isWithdrawal) {
        debugPrint('BluParser: parse failed. No keyword found in: $cleanBody');
        return null;
      }

      // Amount regex - make it more flexible with spaces and currency
      final amountRegex = RegExp(r'(\d[\d,]*)\s*(ریال|تومان)');
      final amountMatch = amountRegex.firstMatch(cleanBody);
      if (amountMatch == null) {
        debugPrint('BluParser: parse failed. Amount regex no match in: $cleanBody');
        return null;
      }
      
      int amount = int.parse(amountMatch.group(1)!.replaceAll(',', ''));
      String amountCurrency = amountMatch.group(2)!;
      if (amountCurrency == 'ریال') {
        amount = amount ~/ 10;
      }
      if (isWithdrawal) amount = -amount;

      // Balance regex
      final balanceRegex = RegExp(r'موجودی:\s*([\d,]+)\s*(ریال|تومان)');
      final balanceMatch = balanceRegex.firstMatch(cleanBody);
      int? balanceAfter;
      if (balanceMatch != null) {
        balanceAfter = int.parse(balanceMatch.group(1)!.replaceAll(',', ''));
        String balCurrency = balanceMatch.group(2)!;
        if (balCurrency == 'ریال') {
          balanceAfter = balanceAfter ~/ 10;
        }
      }
      
      return ParsedTransaction(
        amount: amount,
        type: isDeposit ? TransactionType.income : TransactionType.expense,
        balanceAfter: balanceAfter,
        occurredAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('BluParser: parse error: $e. Body: $body');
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
