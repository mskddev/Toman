import 'package:flutter_test/flutter_test.dart';
import 'package:toman/features/banks/models/parsed_transaction.dart';
import 'package:toman/features/banks/parsers/blu_parser.dart';

void main() {
  group('BluParser Tests', () {
    final parser = BluParser();

    test('should identify bankType as blu', () {
      expect(parser.bankType, 'blu');
    });

    test('should identify valid blu messages', () {
      expect(parser.canParse('blubank', 'بلو\nبرداشت ۵۰,۰۰۰ تومان'), isTrue);
      expect(parser.canParse('BLU', 'واریز مبلغ ۱۰۰,۰۰۰ ریال'), isTrue);
      expect(parser.canParse('982000', 'بلو\nواریز از بابت شبا\nمبلغ ۱,۰۰۰,۰۰۰ ریال'), isTrue);
    });

    test('should ignore non-blu or non-financial messages', () {
      expect(parser.canParse('982000', 'کد تایید شما: ۱۲۳۴'), isFalse);
      expect(parser.canParse('BankSaderat', 'پایانه فروش: ۵۰,۰۰۰-'), isFalse);
      expect(parser.canParse('BLU', 'خوش آمدید به بلوبانک'), isFalse); // No financial keyword (واریز/برداشت)
    });

    test('should parse Tomans withdrawal with balance', () {
      const sms = 'بلو\n'
          'برداشت مبلغ ۵۰,۰۰۰ تومان\n'
          'موجودی: ۱۲۰,۰۰۰ تومان';
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -50000); // Tomans remains unchanged, negative for withdrawal
      expect(parsed.type, TransactionType.expense);
      expect(parsed.balanceAfter, 120000);
    });

    test('should parse Tomans deposit with balance', () {
      const sms = 'بلوبانک\n'
          'واریز مبلغ ۱۰۰,۰۰۰ تومان\n'
          'موجودی: ۲۲۰,۰۰۰ تومان';
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, 100000); // Positive for deposit
      expect(parsed.type, TransactionType.income);
      expect(parsed.balanceAfter, 220000);
    });

    test('should parse Rials withdrawal (converts to Tomans)', () {
      const sms = 'بلو\n'
          'برداشت ۵۰۰,۰۰۰ ریال\n'
          'موجودی: ۱,۲۰۰,۰۰۰ ریال';
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -50000); // 500,000 Rials / 10 = 50,000 Tomans
      expect(parsed.type, TransactionType.expense);
      expect(parsed.balanceAfter, 120000); // 1,200,000 Rials / 10 = 120,000 Tomans
    });

    test('should parse Rials deposit (converts to Tomans)', () {
      const sms = 'BLU\n'
          'واریز ۱,۰۰۰,۰۰۰ ریال\n'
          'موجودی: ۲,۵۰۰,۰۰۰ ریال';
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, 100000); // 1,000,000 Rials / 10 = 100,000 Tomans
      expect(parsed.type, TransactionType.income);
      expect(parsed.balanceAfter, 250000);
    });

    test('should handle Persian numbers inside raw text', () {
      const sms = 'بلو\n'
          'برداشت مبلغ ۴۵,۰۰۰ تومان\n'
          'موجودی: ۸۵,۵۰۰ تومان';
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -45000);
      expect(parsed.balanceAfter, 85500);
    });

    test('should parse real-world Blu Bank expense SMS from logs', () {
      const sms = 'بلو\n'
          'برداشت پول\n'
          'مسعود عزیز، 360,000 ریال از حساب شما پرید.\n'
          'موجودی: 43,636,827 ریال\n'
          '۱۲:۱۲\n'
          '۱۴۰۵.۰۴.۰۸';

      expect(parser.canParse('+989999987641', sms), isTrue);

      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -36000); // 360,000 Rials / 10 = 36,000 Tomans
      expect(parsed.type, TransactionType.expense);
      expect(parsed.balanceAfter, 4363682); // 43,636,827 Rials / 10 = 4,363,682 Tomans
    });

    test('should parse real-world Blu Bank income SMS from logs', () {
      const sms = 'بلو\n'
          'واریز پول\n'
          'مسعود عزیز، 30,000,000 ریال به حساب شما نشست.\n'
          'موجودی: 46,688,027 ریال\n'
          '۱۸:۵۴\n'
          '۱۴۰۵.۰۴.۰۵';

      expect(parser.canParse('+989999987641', sms), isTrue);

      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, 3000000); // 30,000,000 Rials / 10 = 3,000,000 Tomans
      expect(parsed.type, TransactionType.income);
      expect(parsed.balanceAfter, 4668802); // 46,688,027 Rials / 10 = 4,668,802 Tomans
    });
  });
}
