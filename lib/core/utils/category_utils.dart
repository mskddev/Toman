import 'package:flutter/material.dart';

IconData getCategoryIconData(String iconOrName) {
  switch (iconOrName) {
    case '🍔':
    case 'خوراکی':
      return Icons.restaurant_rounded;
    case '🚕':
    case 'حمل و نقل':
      return Icons.directions_car_rounded;
    case '🎮':
    case 'سرگرمی':
      return Icons.sports_esports_rounded;
    case '🏠':
    case 'مسکن':
      return Icons.home_rounded;
    case '💊':
    case 'بهداشت':
      return Icons.medical_services_rounded;
    case '📚':
    case 'آموزش':
      return Icons.school_rounded;
    case '📄':
    case 'قبض':
      return Icons.receipt_long_rounded;
    case '🛍️':
    case 'خرید':
      return Icons.shopping_bag_rounded;
    case '🌐':
    case 'اینترنت':
      return Icons.language_rounded;
    case '💼':
    case 'حقوق':
      return Icons.payments_rounded;
    case '💻':
    case 'فریلنسری':
      return Icons.computer_rounded;
    case '🎁':
    case 'هدیه':
      return Icons.card_giftcard_rounded;
    case '📈':
    case 'سرمایه‌گذاری':
      return Icons.trending_up_rounded;
    case '↩️':
    case 'بازگشت وجه':
      return Icons.keyboard_return_rounded;
    case '📌':
    case 'سایر':
    default:
      return Icons.category_rounded;
  }
}
