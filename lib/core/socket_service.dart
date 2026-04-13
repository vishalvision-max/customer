import 'dart:developer';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class SocketService extends GetxService {
  IO.Socket? _socket;
  final String _socketUrl = 'https://fixmate.visionvivante.in';

  final RxBool isConnected = false.obs;
  String? _currentToken;

  IO.Socket? get socket => _socket;

  @override
  void onInit() {
    super.onInit();
    // We don't auto-initialize with a token here anymore, 
    // we wait for the AppController to call connect(token).
  }

  void connect(String token) {
    if (isConnected.value && _currentToken == token) {
      log('Socket already connected with this token.');
      return;
    }

    _currentToken = token;
    _initializeSocket(token);
  }

  void _initializeSocket(String token) {
    log('Initializing Socket: $_socketUrl');

    _socket?.dispose();
    _socket = IO.io(
      _socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(10000)
          .build(),
    );

    _socket?.onConnect((_) {
      isConnected.value = true;
      log('Socket Connected: ${_socket?.id}');
    });

    _socket?.onDisconnect((_) {
      isConnected.value = false;
      log('Socket Disconnected');
    });

    _socket?.onConnectError((err) {
      isConnected.value = false;
      log('Socket Connection Error: $err');
    });

    _socket?.onError((err) {
      log('Socket Error: $err');
    });
    
    _socket?.onReconnect((attempt) {
      log('Socket Reconnected after $attempt attempts');
    });
    
    _socket?.onReconnectAttempt((attempt) {
      log('Socket Reconnection Attempt: $attempt');
    });
    
    _socket?.onReconnectError((err) {
      log('Socket Reconnection Error: $err');
    });
    
    _socket?.onReconnectFailed((_) {
      log('Socket Reconnection Failed - Max attempts reached');
      isConnected.value = false;
    });
  }

  /// Emit event to server
  void emit(String event, dynamic data) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit(event, data);
    } else {
      log('Socket not connected. Cannot emit $event');
    }
  }

  /// Listen for events
  void on(String event, Function(dynamic) callback) {
    _socket?.on(event, callback);
  }

  /// Stop listening for an event
  void off(String event) {
    _socket?.off(event);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    isConnected.value = false;
    _currentToken = null;
  }

  @override
  void onClose() {
    disconnect();
    super.onClose();
  }
}
