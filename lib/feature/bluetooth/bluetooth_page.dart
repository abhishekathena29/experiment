import 'dart:developer';
import 'package:experiment/services/bluetooth_connections.dart';
import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';

// enum ConnectionState { disconnected, scanning, connecting, connected, error }

class BluetoothConnectionPage extends StatefulWidget {
  const BluetoothConnectionPage({super.key});

  @override
  State<BluetoothConnectionPage> createState() =>
      _BluetoothConnectionPageState();
}

class _BluetoothConnectionPageState extends State<BluetoothConnectionPage> {
  // State variables
  // ConnectionState _connectionState = ConnectionState.disconnected;
  // String _statusMessage = '';
  // String _deviceData = "No data received";
  // String _deviceId = "";

  // // Bluetooth variables
  // BluetoothDevice? _connectedDevice;
  // BluetoothCharacteristic? _readCharacteristic;

  // // Constants
  // static const String targetDeviceName = "ESP32_BLE";
  // static const String serviceUuid = "4fafc201-1fb5-459e-8fcc-c5c9c331914b";

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context.read<BluetoothProvider>().initializeBluetooth();
    });
  }

  @override
  void dispose() {
    Future.microtask(() {
      context.read<BluetoothProvider>().disconnectDevice();
    });
    super.dispose();
  }

  // // Bluetooth Management
  // Future<void> _initializeBluetooth() async {
  //   try {
  //     FlutterBluePlus.adapterState.listen((state) {
  //       if (state != BluetoothAdapterState.on) {
  //         _updateState(ConnectionState.error, 'Bluetooth is not enabled');
  //       }
  //     });
  //   } catch (e) {
  //     _updateState(ConnectionState.error, 'Failed to initialize Bluetooth: $e');
  //   }
  // }

  // Future<void> _toggleConnection() async {
  //   if (_connectionState == ConnectionState.connected) {
  //     await _disconnectDevice();
  //   } else {
  //     await _startScanning();
  //   }
  // }

  // Future<void> _startScanning() async {
  //   if (_connectionState == ConnectionState.scanning ||
  //       _connectionState == ConnectionState.connected) {
  //     return;
  //   }

  //   _updateState(ConnectionState.scanning, 'Scanning for devices...');

  //   try {
  //     FlutterBluePlus.scanResults.listen((results) async {
  //       for (ScanResult result in results) {
  //         if (result.device.advName == targetDeviceName) {
  //           await FlutterBluePlus.stopScan();
  //           await _connectToDevice(result.device);
  //           return;
  //         }
  //       }
  //     });

  //     await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));

  //     // Handle scan timeout
  //     Future.delayed(const Duration(seconds: 10), () {
  //       if (_connectionState == ConnectionState.scanning) {
  //         _updateState(ConnectionState.disconnected, 'Device not found');
  //       }
  //     });
  //   } catch (e) {
  //     _updateState(ConnectionState.error, 'Scan failed: $e');
  //   }
  // }

  // Future<void> _connectToDevice(BluetoothDevice device) async {
  //   try {
  //     _updateState(ConnectionState.connecting, 'Connecting to device...');

  //     _connectedDevice = device;
  //     await device.connect();
  //     await _setupServices(device);

  //     _updateState(ConnectionState.connected, 'Connected successfully');
  //   } catch (e) {
  //     _updateState(ConnectionState.error, 'Connection failed: $e');
  //     _connectedDevice = null;
  //   }
  // }

  // Future<void> _setupServices(BluetoothDevice device) async {
  //   final services = await device.discoverServices();

  //   for (final service in services) {
  //     if (service.uuid.toString() == serviceUuid) {
  //       await _setupCharacteristics(service);
  //       break;
  //     }
  //   }
  // }

  // Future<void> _setupCharacteristics(BluetoothService service) async {
  //   for (final characteristic in service.characteristics) {
  //     if (characteristic.properties.notify || characteristic.properties.read) {
  //       _readCharacteristic = characteristic;
  //       await characteristic.setNotifyValue(true);

  //       characteristic.lastValueStream.listen((value) {
  //         _handleIncomingData(value);
  //       });

  //       log('Setup read characteristic: ${characteristic.uuid}');
  //       break;
  //     }
  //   }
  // }

  // void _handleIncomingData(List<int> value) {
  //   final data = String.fromCharCodes(value);
  //   setState(() {
  //     if (data.startsWith("ESP")) {
  //       _deviceId = data;
  //     }
  //     _deviceData = data;
  //   });
  //   log('Received data: $data');
  // }

  // Future<void> _disconnectDevice() async {
  //   if (_connectedDevice != null) {
  //     try {
  //       await _connectedDevice!.disconnect();
  //     } catch (e) {
  //       log('Error disconnecting: $e');
  //     }
  //   }

  //   if (mounted) {
  //     setState(() {
  //       _connectedDevice = null;
  //       _readCharacteristic = null;
  //       _connectionState = ConnectionState.disconnected;
  //       _statusMessage = '';
  //       _deviceData = "No data received";
  //       _deviceId = "";
  //     });
  //   }
  // }

  // void _updateState(ConnectionState state, String message) {
  //   if (mounted) {
  //     setState(() {
  //       _connectionState = state;
  //       _statusMessage = message;
  //     });
  //   }
  // }

  // // UI Helper Methods
  // Color _getStatusColor() {
  //   switch (_connectionState) {
  //     case ConnectionState.connected:
  //       return Colors.green;
  //     case ConnectionState.error:
  //       return Colors.red;
  //     case ConnectionState.scanning:
  //     case ConnectionState.connecting:
  //       return Colors.orange;
  //     case ConnectionState.disconnected:
  //       return Colors.grey;
  //   }
  // }

  // IconData _getStatusIcon() {
  //   switch (_connectionState) {
  //     case ConnectionState.connected:
  //       return Icons.bluetooth_connected;
  //     case ConnectionState.error:
  //       return Icons.bluetooth_disabled;
  //     case ConnectionState.scanning:
  //     case ConnectionState.connecting:
  //       return Icons.bluetooth_searching;
  //     case ConnectionState.disconnected:
  //       return Icons.bluetooth_disabled;
  //   }
  // }

  // String _getButtonText() {
  //   switch (_connectionState) {
  //     case ConnectionState.scanning:
  //       return 'Scanning...';
  //     case ConnectionState.connecting:
  //       return 'Connecting...';
  //     case ConnectionState.connected:
  //       return 'Disconnect';
  //     case ConnectionState.disconnected:
  //     case ConnectionState.error:
  //       return 'Connect to Device';
  //   }
  // }

  // bool _isLoading() {
  //   return _connectionState == ConnectionState.scanning ||
  //       _connectionState == ConnectionState.connecting;
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF4D9BE6),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'AutoStock',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            _buildConnectionCard(),
            const SizedBox(height: 20),
            _buildDataCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionCard() {
    return Consumer<BluetoothProvider>(
      builder: (context, provider, _) {
        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bluetooth Connection',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C3E50),
                  ),
                ),
                const SizedBox(height: 16),

                // Status Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: provider.getStatusColor().withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        provider.getStatusIcon(),
                        color: provider.getStatusColor(),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            provider.connectionState.name.toUpperCase(),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: provider.getStatusColor(),
                            ),
                          ),
                          if (provider.statusMessage.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              provider.statusMessage,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Connection Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: provider.isLoading()
                        ? null
                        : provider.toggleConnection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          provider.connectionState == ConnectionState.connected
                          ? Colors.red.shade600
                          : const Color(0xFF4D9BE6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 2,
                    ),
                    child: provider.isLoading()
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                provider.getButtonText(),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            provider.getButtonText(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDataCard() {
    return Consumer<BluetoothProvider>(
      builder: (context, provider, _) {
        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.data_usage,
                      color: Color(0xFF4D9BE6),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Device Data',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Device ID
                if (provider.deviceId.isNotEmpty) ...[
                  Text(
                    'Device ID',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Text(
                      provider.deviceId,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Live Data
                Text(
                  'Live Data',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: provider.connectionState == ConnectionState.connected
                        ? Colors.green.shade50
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color:
                          provider.connectionState == ConnectionState.connected
                          ? Colors.green.shade200
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(
                    provider.deviceData,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                      color:
                          provider.connectionState == ConnectionState.connected
                          ? Colors.green.shade800
                          : Colors.grey.shade600,
                    ),
                  ),
                ),

                if (provider.connectionState == ConnectionState.connected) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Receiving data',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
