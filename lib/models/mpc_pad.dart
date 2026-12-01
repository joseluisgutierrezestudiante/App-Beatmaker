import 'package:flutter/material.dart';

@immutable
class MpcPad {
  const MpcPad({
    required this.id,
    required this.label,
    required this.audioPath,
    required this.ledColor,
    this.isMuted = false,
  });

  final String id;
  final String label;
  final String audioPath;
  final Color ledColor;
  final bool isMuted;
}
