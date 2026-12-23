import 'package:material_ui/material_ui.dart';

class ZodiacHelper {
  static ({String name, String symbol, String emoji}) getZodiac(DateTime date) {
    final day = date.day;
    final month = date.month;

    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
      return (name: 'Aries', symbol: '', emoji: '');
    } else if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
      return (name: 'Taurus', symbol: '', emoji: '');
    } else if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) {
      return (name: 'Gemini', symbol: '', emoji: '');
    } else if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) {
      return (name: 'Cancer', symbol: '', emoji: '');
    } else if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) {
      return (name: 'Leo', symbol: '', emoji: '');
    } else if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
      return (name: 'Virgo', symbol: '', emoji: '');
    } else if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) {
      return (name: 'Libra', symbol: '', emoji: '');
    } else if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) {
      return (name: 'Scorpio', symbol: '', emoji: '');
    } else if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) {
      return (name: 'Sagittarius', symbol: '', emoji: '');
    } else if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
      return (name: 'Capricorn', symbol: '', emoji: '');
    } else if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
      return (name: 'Aquarius', symbol: '', emoji: '');
    } else {
      return (name: 'Pisces', symbol: '', emoji: '');
    }
  }

  /// Resolves a Material icon for a milestone or gift icon key.
  static IconData milestoneIcon(String key) {
    switch (key) {
      case 'favorite':
        return Icons.favorite_rounded;
      case 'diamond':
        return Icons.diamond_rounded;
      case 'flight':
        return Icons.flight_takeoff_rounded;
      case 'mail':
        return Icons.mail_outline_rounded;
      case 'cake':
        return Icons.cake_rounded;
      case 'beach_access':
        return Icons.beach_access_rounded;
      case 'celebration':
        return Icons.celebration_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'coffee':
        return Icons.coffee_rounded;
      case 'local_drink':
        return Icons.local_drink_rounded;
      case 'local_florist':
        return Icons.local_florist_rounded;
      case 'card_giftcard':
        return Icons.card_giftcard_rounded;
      case 'wine_bar':
        return Icons.wine_bar_rounded;
      default:
        return Icons.favorite_rounded;
    }
  }

  static int getDaysUntilBirthday(DateTime birthday) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var nextBirthday = DateTime(today.year, birthday.month, birthday.day);

    if (nextBirthday.isBefore(today)) {
      nextBirthday = DateTime(today.year + 1, birthday.month, birthday.day);
    }
    return nextBirthday.difference(today).inDays;
  }
}
