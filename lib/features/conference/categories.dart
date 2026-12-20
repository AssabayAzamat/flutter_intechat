import 'package:flutter/material.dart';

const conferenceCategories = [
  'General',
  'Mobile',
  'AI',
  'Web',
  'Cloud',
  'DevOps',
  'Design',
];

Color categoryColor(String category) => switch (category) {
  'Mobile' => const Color(0xFF2196F3),
  'AI' => const Color(0xFF8B5CF6),
  'Web' => const Color(0xFF10B981),
  'Cloud' => const Color(0xFF06B6D4),
  'DevOps' => const Color(0xFFF59E0B),
  'Design' => const Color(0xFFEC4899),
  _ => const Color(0xFF6366F1),
};
