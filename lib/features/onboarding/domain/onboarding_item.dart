import 'package:material_ui/material_ui.dart';

class OnboardingItem {
  final String title;
  final String subtitle;
  final String highlightWord;
  final String imagePath;
  final IconData? icon;
  final List<Color> gradientColors;

  const OnboardingItem({
    required this.title,
    required this.subtitle,
    required this.highlightWord,
    required this.imagePath,
    this.icon,
    required this.gradientColors,
  });
}
