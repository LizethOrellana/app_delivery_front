import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../constants/api_constants.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  bool _isConnected = false;

  Stream<Map<String, dynamic>> get messages => _messageController.stream;
  bool get isConnected => _isConnected;

  void connect(String token) {
    try {
      _channel = WebSocketChannel.connect(
        Uri.parse('${ApiConstants.wsUrl}?token=$token'),
      );
      _isConnected = true;

      _channel!.stream.listen(
        (data) {
          final message = jsonDecode(data as String);
          _messageController.add(message);
        },
        onError: (error) {
          _isConnected = false;
          Future.delayed(const Duration(seconds: 5), () => connect(token));
        },
        onDone: () => _isConnected = false,
      );
    } catch (e) {
      _isConnected = false;
    }
  }

  void send(Map<String, dynamic> data) {
    if (_isConnected && _channel != null) {
      _channel!.sink.add(jsonEncode(data));
    }
  }

  void sendLocation(double lat, double lon, int orderId) {
    send({'type': 'location', 'orderId': orderId, 'lat': lat, 'lon': lon});
  }

  void subscribeToOrder(int orderId) {
    send({'type': 'subscribe', 'orderId': orderId});
  }

  void disconnect() {
    _channel?.sink.close();
    _isConnected = false;
  }

  void dispose() {
    disconnect();
    _messageController.close();
  }
}
