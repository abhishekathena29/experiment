import 'dart:async';

import 'package:experiment/anaisha/music_page.dart';
import 'package:experiment/anaisha/pitch_finder.dart';
import 'package:experiment/feature/bluetooth/bluetooth_page.dart';
import 'package:experiment/services/bluetooth_connections.dart';
import 'package:experiment/services/local_notification.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => BluetoothProvider())],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  double _currentValue = 0.0;
  Timer? _simulatedDataTimer;

  @override
  void initState() {
    super.initState();
    initServices();

    // Simulate BLE data every 3 seconds
    // _simulatedDataTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
    //   double newValue = Random().nextDouble() * 100; // 0 to 100
    //   setState(() {
    //     _currentValue = newValue;
    //   });
    //   _alertService.processValue(newValue, context);
    // });
  }

  Future<void> initServices() async {
    await ThresholdAlertService(threshold: 50).init();

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'foreground_channel_id',
        channelName: 'Foreground Service',
        channelDescription: 'Keeps BLE running in background',
      ),
      iosNotificationOptions: IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(10),
      ),
    );

    FlutterForegroundTask.startService(
      notificationTitle: 'BLE Monitoring Active',
      notificationText: 'Monitoring device data in background...',
    );

    // Start BLE (example)
    // bleService.startListeningToBle('YOUR_DEVICE_ID', YOUR_CHARACTERISTIC_UUID);
  }

  @override
  void dispose() {
    // _alertService.dispose();
    // _simulatedDataTimer?.cancel();
    super.dispose();
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: NoteDetectorPage(),
    );
  }
}
