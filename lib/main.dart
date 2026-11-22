import 'package:flutter/material.dart';

import 'ui/beatmaker_screen.dart';
import 'ui/login_screen.dart';
import 'ui/studio_theme.dart';

void main() {
  runApp(
    MaterialApp(
      title: 'MONOLITO BEATS',
      debugShowCheckedModeBanner: false,
      theme: StudioTheme.data,
      home: LoginScreen(studioBuilder: (_) => const BeatmakerScreen()),
    ),
  );
}
