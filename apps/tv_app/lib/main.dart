import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'features/alarm_engine/domain/services/alarm_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await configureDependencies();
  // Start scheduling before the first frame so an alarm that launched the
  // app is picked up immediately.
  await sl<AlarmEngine>().start();
  runApp(const WakelistTvApp());
}
