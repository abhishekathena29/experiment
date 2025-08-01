import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class ThresholdAlertService with WidgetsBindingObserver {
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final double threshold;
  bool _alertShown = false;
  bool _isAppInForeground = true;

  ThresholdAlertService({required this.threshold});

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(initSettings);

    // Request permission for Android 13+
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  void processValue(double value, BuildContext context) {
    if (value > threshold && !_alertShown) {
      _alertShown = true;

      if (_isAppInForeground) {
        _showAlertDialog(context, value);
      } else {
        _showNotification(value);
      }
    } else if (value <= threshold) {
      _alertShown = false;
    }
  }

  void _showAlertDialog(BuildContext context, double value) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Threshold Crossed"),
        content: Text("Value: $value has crossed threshold $threshold"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  Future<void> _showNotification(double value) async {
    const androidDetails = AndroidNotificationDetails(
      'threshold_channel',
      'Threshold Alerts',
      importance: Importance.max,
      priority: Priority.high,
    );

    const details = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      0,
      'Threshold Crossed',
      'Value: $value exceeded threshold $threshold',
      details,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppInForeground = state == AppLifecycleState.resumed;
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }
}
