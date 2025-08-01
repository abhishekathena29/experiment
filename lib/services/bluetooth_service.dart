// import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
// import 'notification_service.dart';

// class BleService {
//   final flutterReactiveBle = FlutterReactiveBle();
//   late DiscoveredDevice device;
//   Stream<List<int>>? characteristicStream;

//   final threshold = 50.0;
//   bool _alertShown = false;

//   void startListeningToBle(String deviceId, Uuid characteristicUuid) {
//     characteristicStream = flutterReactiveBle.subscribeToCharacteristic(
//       QualifiedCharacteristic(
//         serviceId: Uuid(data),
//         characteristicId: characteristicUuid,
//         deviceId: deviceId,
//       ),
//     );

//     characteristicStream!.listen((data) {
//       double value = parseValue(data);
//       checkThreshold(value);
//     });
//   }

//   double parseValue(List<int> data) {
//     final str = String.fromCharCodes(data);
//     return double.tryParse(str) ?? 0;
//   }

//   void checkThreshold(double value) {
//     if (value > threshold && !_alertShown) {
//       _alertShown = true;
//       NotificationService.show("Value $value crossed threshold $threshold");
//     } else if (value <= threshold) {
//       _alertShown = false;
//     }
//   }
// }
