import 'package:flutter_test/flutter_test.dart';
import 'package:toman/features/banks/models/parsed_transaction.dart';
import 'package:toman/features/banks/parsers/saderat_parser.dart';

void main() {
  group('SaderatParser Tests', () {
    final parser = SaderatParser();

    test('should identify bankType as saderat', () {
      expect(parser.bankType, 'saderat');
    });

    test('should parse POS Terminal withdrawal (Type A, Sample 1)', () {
      const sms = 'پايانه فروش: 860,000-\n'
          ' حساب:60004\n'
          ' مانده:220,327,178\n'
          ' 0418 - 10:57';
      
      expect(parser.canParse('BankSaderat', sms), isTrue);
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -86000); // 860,000 Rials / 10 = 86,000 Tomans (negative for withdrawal)
      expect(parsed.type, TransactionType.expense);
      expect(parsed.balanceAfter, 22032717); // 220,327,178 Rials / 10 = 22,032,717 Tomans
    });

    test('should parse POS Terminal withdrawal (Type A, Sample 2)', () {
      const sms = 'پايانه فروش: 1,760,000-\n'
          ' حساب:60004\n'
          ' مانده:221,188,978\n'
          ' 0417 - 12:52';
      
      expect(parser.canParse('BankSaderat', sms), isTrue);
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -176000);
      expect(parsed.type, TransactionType.expense);
      expect(parsed.balanceAfter, 22118897);
    });

    test('should parse Paya Deposit (Type B, Sample 3)', () {
      const sms = 'بانك صادرات ايران\n'
          'واريز\n'
          'از بابت: پايا\n'
          'كارت: 5617\n'
          'مبلغ: 208131536\n'
          '14050407-18:02:47';
      
      expect(parser.canParse('BankSaderat', sms), isTrue);
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, 20813153); // 208,131,536 Rials / 10 = 20,813,153 Tomans
      expect(parsed.type, TransactionType.income);
      expect(parsed.balanceAfter, isNull);
    });

    test('should parse Paya Deposit (Type A, Sample 4)', () {
      const sms = 'پايا: 107,422,728+\n'
          ' حساب:60004\n'
          ' مانده:109,112,042\n'
          ' 0317 - 19:12';
      
      expect(parser.canParse('BankSaderat', sms), isTrue);
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, 10742272);
      expect(parsed.type, TransactionType.income);
      expect(parsed.balanceAfter, 10911204);
    });

    test('should parse POS Terminal withdrawal (Type A, Sample 5)', () {
      const sms = 'پايانه فروش: 3,810,000-\n'
          ' حساب:60004\n'
          ' مانده:1,689,314\n'
          ' 0312 - 19:25';
      
      expect(parser.canParse('BankSaderat', sms), isTrue);
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -381000);
      expect(parsed.type, TransactionType.expense);
      expect(parsed.balanceAfter, 168931);
    });

    test('should parse Transfer & Fee withdrawal (Type A, Sample 6)', () {
      const sms = 'انتقال+كارمزد: 100,037,800-\n'
          ' حساب:60004\n'
          ' مانده:5,499,314\n'
          ' 0305 - 16:22';
      
      expect(parser.canParse('BankSaderat', sms), isTrue);
      
      final parsed = parser.parse(sms);
      expect(parsed, isNotNull);
      expect(parsed!.amount, -10003780);
      expect(parsed.type, TransactionType.expense);
      expect(parsed.balanceAfter, 549931);
    });

    test('should handle random sender numbers if the body matches structure', () {
      const sms = 'پايانه فروش: 860,000-\n'
          ' حساب:60004\n'
          ' مانده:220,327,178\n'
          ' 0418 - 10:57';
      
      expect(parser.canParse('10002030', sms), isTrue);
    });

    test('should not parse non-financial messages', () {
      const otpSms = 'رمز یکبار مصرف شما: 123456';
      expect(parser.canParse('BankSaderat', otpSms), isFalse);
      expect(parser.parse(otpSms), isNull);
    });
  });
}
