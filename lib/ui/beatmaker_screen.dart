import 'package:flutter/material.dart';

import '../controllers/reminder_controller.dart';
import '../controllers/studio_controller.dart';
import 'studio_shell.dart';

class BeatmakerScreen extends StatefulWidget {
  const BeatmakerScreen({super.key});

  @override
  State<BeatmakerScreen> createState() => _BeatmakerScreenState();
}

class _BeatmakerScreenState extends State<BeatmakerScreen> {
  late final StudioController _controller;
  late final ReminderController _reminderController;

  @override
  void initState() {
    super.initState();
    _controller = StudioController();
    _reminderController = ReminderController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StudioShell(
      controller: _controller,
      reminderController: _reminderController,
    );
  }
}
