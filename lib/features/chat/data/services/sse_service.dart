import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Kamulog V2 — SSE (Server-Sent Events) Servisi.
///
/// Sunucudan gerçek zamanlı mesaj eventleri dinler.
/// Event tipleri: `new_message`, `message_delivered`, `message_read`.
class SseService {
  SseService({required SecureStorageService storage}) : _storage = storage;

  final SecureStorageService _storage;
  String? _userId;

  http.Client? _client;
  StreamSubscription<String>? _subscription;
  Timer? _reconnectTimer;

  bool _isConnected = false;
  bool _shouldReconnect = true;

  /// SSE olay akışı.
  final _eventController = StreamController<SseEvent>.broadcast();
  Stream<SseEvent> get events => _eventController.stream;

  /// SSE bağlantısını başlat.
  Future<void> connect({String? userId}) async {
    if (_isConnected) return;

    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return;

    _userId = userId;
    _shouldReconnect = true;
    await _doConnect(token);
  }

  Future<void> _doConnect(String token) async {
    try {
      _client?.close();
      _client = http.Client();

      // userId olarak gerçek kullanıcı ID'si gönder, token değil!
      final queryUserId = _userId ?? token;
      final url = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.messagesStream}?userId=$queryUserId',
      );

      final request = http.Request('GET', url);
      request.headers.addAll({
        'Authorization': 'Token $token',
        'Accept': 'text/event-stream',
        'Cache-Control': 'no-cache',
      });

      final response = await _client!.send(request);

      if (response.statusCode != 200) {
        debugPrint('[SSE] Bağlantı başarısız: ${response.statusCode}');
        _scheduleReconnect(token);
        return;
      }

      _isConnected = true;
      debugPrint('[SSE] Bağlandı ✅');

      // UTF-8 decode + satır satır ayrıştır
      String buffer = '';
      _subscription = response.stream
          .transform(utf8.decoder)
          .listen(
            (chunk) {
              buffer += chunk;
              final lines = buffer.split('\n');
              // Son satır tamamlanmamış olabilir — buffer'da tut
              buffer = lines.removeLast();

              String? currentEvent;
              String? currentData;

              for (final line in lines) {
                if (line.startsWith('event:')) {
                  currentEvent = line.substring(6).trim();
                } else if (line.startsWith('data:')) {
                  currentData = line.substring(5).trim();
                } else if (line.isEmpty &&
                    currentEvent != null &&
                    currentData != null) {
                  // Boş satır = event sonu
                  _handleEvent(currentEvent, currentData);
                  currentEvent = null;
                  currentData = null;
                }
              }

              // event: + data: aynı bloktaysa ama '\n\n' ile bitmemişse
              if (currentEvent != null && currentData != null) {
                _handleEvent(currentEvent, currentData);
              }
            },
            onError: (error) {
              debugPrint('[SSE] Hata: $error');
              _isConnected = false;
              _scheduleReconnect(token);
            },
            onDone: () {
              debugPrint('[SSE] Bağlantı kapandı');
              _isConnected = false;
              _scheduleReconnect(token);
            },
          );
    } catch (e) {
      debugPrint('[SSE] Bağlantı hatası: $e');
      _isConnected = false;
      _scheduleReconnect(token);
    }
  }

  void _handleEvent(String event, String data) {
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      _eventController.add(SseEvent(type: event, data: json));
      debugPrint('[SSE] Event: $event');
    } catch (e) {
      debugPrint('[SSE] JSON parse hatası: $e');
    }
  }

  void _scheduleReconnect(String token) {
    if (!_shouldReconnect) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      debugPrint('[SSE] Yeniden bağlanıyor...');
      _doConnect(token);
    });
  }

  /// SSE bağlantısını kapat.
  void disconnect() {
    _shouldReconnect = false;
    _isConnected = false;
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _client?.close();
    _subscription = null;
    _client = null;
    debugPrint('[SSE] Bağlantı kapatıldı 🔌');
  }

  /// Kaynakları temizle.
  void dispose() {
    disconnect();
    _eventController.close();
  }
}

/// Tek bir SSE olayını temsil eder.
class SseEvent {
  const SseEvent({required this.type, required this.data});
  final String type;
  final Map<String, dynamic> data;
}

/// Riverpod provider — Auth durumuna bağlı yaşam döngüsü.
final sseServiceProvider = Provider<SseService>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final service = SseService(storage: storage);

  ref.onDispose(() => service.dispose());

  return service;
});
