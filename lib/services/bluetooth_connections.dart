import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

enum ConnectionState { disconnected, scanning, connecting, connected, error }

class BluetoothProvider with ChangeNotifier {
  ConnectionState connectionState = ConnectionState.disconnected;
  String statusMessage = '';
  String deviceData = "No data received";
  String deviceId = "";

  // Bluetooth variables
  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? readCharacteristic;

  // Constants
  static const String targetDeviceName = "ESP32_BT_Sender";
  static const String serviceUuid = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";
  // Bluetooth Management
  Future<void> initializeBluetooth() async {
    try {
      FlutterBluePlus.adapterState.listen((state) {
        if (state != BluetoothAdapterState.on) {
          _updateState(ConnectionState.error, 'Bluetooth is not enabled');
        }
      });
    } catch (e) {
      _updateState(ConnectionState.error, 'Failed to initialize Bluetooth: $e');
    }
  }

  Future<void> toggleConnection() async {
    if (connectionState == ConnectionState.connected) {
      await disconnectDevice();
    } else {
      await _startScanning();
    }
  }

  Future<void> _startScanning() async {
    if (connectionState == ConnectionState.scanning ||
        connectionState == ConnectionState.connected) {
      return;
    }

    _updateState(ConnectionState.scanning, 'Scanning for devices...');

    try {
      FlutterBluePlus.scanResults.listen((results) async {
        for (ScanResult result in results) {
          if (result.device.advName == targetDeviceName) {
            await FlutterBluePlus.stopScan();
            await _connectToDevice(result.device);
            return;
          }
        }
      });

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));

      // Handle scan timeout
      Future.delayed(const Duration(seconds: 10), () {
        if (connectionState == ConnectionState.scanning) {
          _updateState(ConnectionState.disconnected, 'Device not found');
        }
      });
    } catch (e) {
      _updateState(ConnectionState.error, 'Scan failed: $e');
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      _updateState(ConnectionState.connecting, 'Connecting to device...');

      connectedDevice = device;
      await device.connect();
      await _setupServices(device);

      _updateState(ConnectionState.connected, 'Connected successfully');
    } catch (e) {
      _updateState(ConnectionState.error, 'Connection failed: $e');
      connectedDevice = null;
    }
  }

  Future<void> _setupServices(BluetoothDevice device) async {
    final services = await device.discoverServices();

    for (final service in services) {
      if (service.uuid.toString() == serviceUuid) {
        await _setupCharacteristics(service);
        break;
      }
    }
  }

  Future<void> _setupCharacteristics(BluetoothService service) async {
    for (final characteristic in service.characteristics) {
      if (characteristic.properties.notify || characteristic.properties.read) {
        readCharacteristic = characteristic;
        await characteristic.setNotifyValue(true);

        characteristic.lastValueStream.listen((value) {
          _handleIncomingData(value);
        });

        log('Setup read characteristic: ${characteristic.uuid}');
        break;
      }
    }
  }

  void _handleIncomingData(List<int> value) {
    final data = String.fromCharCodes(value);
    if (data.startsWith("ESP")) {
      deviceId = data;
    }
    deviceData = data;
    notifyListeners();
    log('Received data: $data');
  }

  Future<void> disconnectDevice() async {
    if (connectedDevice != null) {
      try {
        await connectedDevice!.disconnect();
      } catch (e) {
        log('Error disconnecting: $e');
      }
    }

    connectedDevice = null;
    readCharacteristic = null;
    connectionState = ConnectionState.disconnected;
    statusMessage = '';
    deviceData = "No data received";
    deviceId = "";
    notifyListeners();
  }

  void _updateState(ConnectionState state, String message) {
    connectionState = state;
    statusMessage = message;
    notifyListeners();
  }

  // UI Helper Methods
  Color getStatusColor() {
    switch (connectionState) {
      case ConnectionState.connected:
        return Colors.green;
      case ConnectionState.error:
        return Colors.red;
      case ConnectionState.scanning:
      case ConnectionState.connecting:
        return Colors.orange;
      case ConnectionState.disconnected:
        return Colors.grey;
    }
  }

  IconData getStatusIcon() {
    switch (connectionState) {
      case ConnectionState.connected:
        return Icons.bluetooth_connected;
      case ConnectionState.error:
        return Icons.bluetooth_disabled;
      case ConnectionState.scanning:
      case ConnectionState.connecting:
        return Icons.bluetooth_searching;
      case ConnectionState.disconnected:
        return Icons.bluetooth_disabled;
    }
  }

  String getButtonText() {
    switch (connectionState) {
      case ConnectionState.scanning:
        return 'Scanning...';
      case ConnectionState.connecting:
        return 'Connecting...';
      case ConnectionState.connected:
        return 'Disconnect';
      case ConnectionState.disconnected:
      case ConnectionState.error:
        return 'Connect to Device';
    }
  }

  bool isLoading() {
    return connectionState == ConnectionState.scanning ||
        connectionState == ConnectionState.connecting;
  }
}
