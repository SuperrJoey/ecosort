import 'package:flutter/material.dart';

class CategoryBadge extends StatelessWidget {
  final String category;

  const CategoryBadge({super.key, required this.category});

  Color _colorForCategory() {
    final normalized = category.toLowerCase();
    if (normalized.contains('organic')) return const Color(0xFF2E7D32);
    if (normalized.contains('plastic')) return const Color(0xFF1E88E5);
    if (normalized.contains('paper')) return const Color(0xFFF9A825);
    if (normalized.contains('hazardous')) return const Color(0xFFC62828);
    if (normalized.contains('e-waste')) return const Color(0xFF6A1B9A);
    return const Color(0xFF455A64);
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorForCategory();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        category,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
