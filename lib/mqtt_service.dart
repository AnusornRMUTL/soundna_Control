import 'dart:async';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_browser_client.dart'; // For Web support

class MqttService {
  MqttBrowserClient? client;
  StreamController<String> _statusController = StreamController<String>.broadcast();
  Stream<String> get statusStream => _statusController.stream;

  bool get isConnected => client?.connectionStatus?.state == MqttConnectionState.connected;

  Future<void> connect(String broker, int port) async {
    // Client ID format: kiosk_web_xxxx
    final clientID = "kiosk_web_${DateTime.now().millisecondsSinceEpoch % 10000}";
    
    // Create the client for Web (WebSocket)
    client = MqttBrowserClient('ws://$broker', clientID);
    client!.port = port;
    client!.keepAlivePeriod = 30;
    client!.onDisconnected = _onDisconnected;
    client!.onConnected = _onConnected;
    client!.onSubscribed = _onSubscribed;
    
    // Set standard websocket configuration
    // Note: 'ws://' is handled by the browser client effectively
    
    final connMess = MqttConnectMessage()
        .withClientIdentifier(clientID)
        .startClean() // Non persistent session for web
        .withWillQos(MqttQos.atLeastOnce);
    client!.connectionMessage = connMess;

    try {
      _statusController.add("Connecting to $broker...");
      await client!.connect();
    } on Exception catch (e) {
      _statusController.add("Connection failed: $e");
      client!.disconnect();
    }
  }

  void _onConnected() {
    _statusController.add("Connected");
    // Optionally subscribe to status topic if needed
    // client!.subscribe("home/timer/esp32_1/status", MqttQos.atLeastOnce);
  }

  void _onDisconnected() {
    _statusController.add("Disconnected");
  }

  void _onSubscribed(String topic) {
    print('Subscribed to $topic');
  }

  void publish(String topic, String message) {
    if (client?.connectionStatus?.state == MqttConnectionState.connected) {
      final builder = MqttClientPayloadBuilder();
      builder.addString(message);
      client!.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
    } else {
      _statusController.add("Cannot send: Not connected");
    }
  }

  void disconnect() {
    client?.disconnect();
  }
}
