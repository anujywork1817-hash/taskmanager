import 'package:flutter/material.dart';
import '../utils/constants.dart';

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(50)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.getCard(context), color.withAlpha(13)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withAlpha(38),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12)),
          if (subtitle != null)
            Text(subtitle!, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
        ],
      ),
    );
  }
}

class CoinWidget extends StatelessWidget {
  final int coins;
  final double size;

  const CoinWidget({super.key, required this.coins, this.size = 1.0});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28 * size,
          height: 28 * size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [Color(0xFFFFEB3B), AppColors.gold]),
            boxShadow: [BoxShadow(color: AppColors.gold.withAlpha(102), blurRadius: 8, spreadRadius: 1)],
          ),
          child: Icon(Icons.monetization_on, color: const Color(0xFF8B6900), size: 18 * size),
        ),
        const SizedBox(width: 6),
        Text(
          '$coins',
          style: TextStyle(fontSize: 18 * size, fontWeight: FontWeight.bold, color: AppColors.gold),
        ),
      ],
    );
  }
}
