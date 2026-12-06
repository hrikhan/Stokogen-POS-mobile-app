import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';

class RealtimeEvent {
  const RealtimeEvent({required this.type, required this.data});
  final String type;
  final Map<String, dynamic> data;

  String? get id => data['id'] as String?;
  String? get branchId => data['branch_id'] as String?;

  /// Prefix match helper: `e.is('order')`, `e.is('kitchen_ticket')`.
  bool of(String prefix) => type.startsWith('$prefix.');
}

/// One WebSocket for the selected branch. Events only say *what changed*:
/// screens refetch. Missed events are not replayed, so [reconnected] fires
/// after every (re)connect and screens must refetch then too.
class RealtimeService {
  RealtimeService(this._tokens, this._dio);

  final TokenStorage _tokens;
  final Dio _dio;

  final _events = StreamController<RealtimeEvent>.broadcast();
  final _reconnected = StreamController<void>.broadcast();

  Stream<RealtimeEvent> get events => _events.stream;
  Stream<void> get reconnected => _reconnected.stream;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _ping;
  Timer? _pongTimeout;
  Timer? _retry;
  String? _branchId;
  bool _wanted = false;
  int _attempt = 0;

  /// Connect (or switch branch). Roles that are refused (waiter, inventory,
  /// warehouse) must not call this.
  Future<void> connect(String? branchId) async {
    _branchId = branchId;
    _wanted = true;
    _attempt = 0;
    await _open();
  }

  void disconnect() {
    _wanted = false;
    _teardown();
  }

  /// App went to background.
  void pause() => _teardown();

  /// App returned to foreground.
  Future<void> resume() async {
    if (_wanted && _channel == null) await _open();
  }

  Future<void> _open() async {
    _teardown();
    final token = await _tokens.access;
    if (token == null || !_wanted) return;
    final base = AppConfig.apiBaseUrl.replaceFirst(RegExp('^http'), 'ws');
    final uri = Uri.parse(
      '$base/ws/updates/',
    ).replace(queryParameters: {'token': token, 'branch_id': ?_branchId});
    try {
      final ch = WebSocketChannel.connect(uri);
      _channel = ch;
      await ch.ready;
      _attempt = 0;
      _sub = ch.stream.listen(
        _onMessage,
        onDone: () => _onClosed(ch),
        onError: (_) => _onClosed(ch),
      );
      _ping = Timer.periodic(const Duration(seconds: 40), (_) => _sendPing());
      _reconnected.add(null);
    } catch (_) {
      _onClosed(_channel);
    }
  }

  void _sendPing() {
    _channel?.sink.add(jsonEncode({'type': 'ping'}));
    _pongTimeout?.cancel();
    _pongTimeout = Timer(
      const Duration(seconds: 10),
      () => _onClosed(_channel),
    );
  }

  void _onMessage(dynamic raw) {
    try {
      final m = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = m['type'] as String? ?? '';
      if (type == 'pong') {
        _pongTimeout?.cancel();
        return;
      }
      if (type == 'connected') return;
      _events.add(RealtimeEvent(type: type, data: m));
    } catch (_) {}
  }

  Future<void> _onClosed(WebSocketChannel? ch) async {
    if (ch != null && ch != _channel) return;
    final code = _channel?.closeCode;
    _teardown();
    if (!_wanted || code == 4403) return;
    if (code == 4401) {
      // Token expired: any authed call triggers the refresh interceptor.
      try {
        await _dio.get<dynamic>('/api/auth/me/');
      } catch (_) {}
    }
    final delay = Duration(seconds: [1, 2, 4, 8, 16, 30][_attempt.clamp(0, 5)]);
    _attempt++;
    _retry = Timer(delay, _open);
  }

  void _teardown() {
    _ping?.cancel();
    _pongTimeout?.cancel();
    _retry?.cancel();
    _sub?.cancel();
    _channel?.sink.close();
    _channel = null;
  }
}
