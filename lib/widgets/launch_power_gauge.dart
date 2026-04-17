import 'package:flutter/material.dart';

class LaunchPowerGauge extends StatelessWidget {
  final int power;
  final int maxPower;

  const LaunchPowerGauge({
    super.key,
    required this.power,
    this.maxPower = 200,
  });

  Color _color(double ratio) {
    if (ratio < 0.4) return Colors.blueGrey;
    if (ratio < 0.7) return const Color(0xFF00B4D8);
    if (ratio < 0.9) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    final ratio = (power / maxPower).clamp(0.0, 1.0);
    final color = _color(ratio);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Launch Power',
                  style: TextStyle(color: Colors.white54, fontSize: 13)),
              Text(
                power == 0 ? '--' : '$power',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 12,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _powerLabel(ratio),
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'Max: $maxPower',
                style: const TextStyle(fontSize: 11, color: Colors.white24),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _powerLabel(double ratio) {
    if (ratio == 0) return 'No launch';
    if (ratio < 0.4) return 'Weak';
    if (ratio < 0.7) return 'Good';
    if (ratio < 0.9) return 'Strong';
    return 'Max Power!';
  }
}
