import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'dart:developer';

class AppSocketService {
  final String baseUrl;
  IO.Socket? _socket;
  bool _isConnecting = false;

  AppSocketService({required this.baseUrl});

  bool get isConnected => _socket?.connected ?? false;
  bool get isConnecting => _isConnecting;

  void connect({
    required String token,
    Map<String, dynamic>? auth,
    Map<String, dynamic>? query,
    Map<String, dynamic>? extraHeaders,
    String? baseUrlOverride,
    bool force = false,
  }) {
    if (isConnected && !force) return;
    _isConnecting = true;
    final url = baseUrlOverride ?? baseUrl;
    log('Connecting to socket: $url');

    _socket?.dispose();
    _socket = IO.io(
      url,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token, ...?auth})
          .setQuery({...?query})
          .setExtraHeaders({...?extraHeaders})
          .enableAutoConnect()
          .build(),
    );

    _socket?.onConnect((_) {
      _isConnecting = false;
      log('Socket Connected: ${_socket?.id}');
    });

    _socket?.onDisconnect((_) {
      _isConnecting = false;
      log('Socket Disconnected');
    });

    _socket?.onConnectError((err) {
      _isConnecting = false;
      log('Socket Connection Error: $err');
    });
  }

  void disconnect() {
    _socket?.disconnect();
    _isConnecting = false;
  }
}
