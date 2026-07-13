import 'package:flutter/foundation.dart';
import '../models/parsed_transaction.dart';
import 'bank_parser.dart';

class SaderatParser implements BankParser {
  @override
  String get bankType => 'saderat';

  @override
  bool canParse(String sender, String body) {
    final cleanBody = _normalizeAndConvertNumbers(body);
    
    // Type A: Has account, balance, and amount line with sign
    final lines = cleanBody.split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
        
    final hasTypeAStructure = lines.length >= 3 &&
        cleanBody.contains('حساب:') &&
        cleanBody.contains('مانده:') &&
        RegExp(r'^([^:]+):\s*([\d,]+)\s*([\+\-])').hasMatch(lines[0]);

    // Type B: Contains "بانک صادرات ایران", deposit/withdrawal keywords, and amount
    final hasTypeBStructure = cleanBody.contains('بانک صادرات ایران') &&
        (cleanBody.contains('واریز') || cleanBody.contains('برداشت')) &&
        cleanBody.contains('مبلغ:');

    return hasTypeAStructure || hasTypeBStructure;
  }

  @override
  ParsedTransaction? parse(String body) {
    try {
      final cleanBody = _normalizeAndConvertNumbers(body);
      final lines = cleanBody.split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      
      // Try Type A parsing
      if (lines.isNotEmpty) {
        final typeARegex = RegExp(r'^([^:]+):\s*([\d,]+)\s*([\+\-])');
        final match = typeARegex.firstMatch(lines[0]);
        if (match != null) {
          final sign = match.group(3)!;
          final amountStr = match.group(2)!.replaceAll(',', '');
          int amount = int.parse(amountStr) ~/ 10; // Convert Rials to Tomans
          
          final isDeposit = sign == '+';
          if (!isDeposit) {
            amount = -amount;
          }
          
          int? balanceAfter;
          for (final line in lines) {
            if (line.startsWith('مانده:')) {
              final balanceStr = line.substring('مانده:'.length).trim().replaceAll(',', '');
              final parsedBalance = int.tryParse(balanceStr);
              if (parsedBalance != null) {
                balanceAfter = parsedBalance ~/ 10; // Convert Rials to Tomans
              }
              break;
            }
          }
          
          return ParsedTransaction(
            amount: amount,
            type: isDeposit ? TransactionType.income : TransactionType.expense,
            balanceAfter: balanceAfter,
            occurredAt: DateTime.now(),
          );
        }
      }
      
      // Try Type B parsing
      if (cleanBody.contains('بانک صادرات ایران')) {
        final isDeposit = cleanBody.contains('واریز');
        final isWithdrawal = cleanBody.contains('برداشت');
        
        if (isDeposit || isWithdrawal) {
          int? amount;
          for (final line in lines) {
            if (line.startsWith('مبلغ:')) {
              final amountStr = line.substring('مبلغ:'.length).trim().replaceAll(',', '');
              final parsedAmount = int.tryParse(amountStr);
              if (parsedAmount != null) {
                amount = parsedAmount ~/ 10; // Convert Rials to Tomans
              }
              break;
            }
          }
          
          if (amount != null) {
            if (isWithdrawal) {
              amount = -amount;
            }
            return ParsedTransaction(
              amount: amount,
              type: isDeposit ? TransactionType.income : TransactionType.expense,
              balanceAfter: null, // Type B doesn't have balance in the examples
              occurredAt: DateTime.now(),
            );
          }
        }
      }
      
      return null;
    } catch (e) {
      debugPrint('SaderatParser: parse error: $e. Body: $body');
      return null;
    }
  }

  String _normalizeAndConvertNumbers(String input) {
    const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    const englishDigits = '0123456789';
    String output = input;
    for (int i = 0; i < 10; i++) {
      output = output.replaceAll(persianDigits[i], englishDigits[i]);
      output = output.replaceAll(arabicDigits[i], englishDigits[i]);
    }
    
    // Normalize Arabic Yeh and Kaf to Persian
    output = output.replaceAll('ي', 'ی');
    output = output.replaceAll('ك', 'ک');
    
    return output;
  }
}
