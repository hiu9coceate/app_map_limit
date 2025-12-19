import 'package:flutter/material.dart';

class Recognition {
  final Rect location;
  final String label;
  final double score;

  Recognition({
    required this.location,
    required this.label,
    required this.score,
  });
}
