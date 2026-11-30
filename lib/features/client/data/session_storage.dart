import 'package:flutter/services.dart';

abstract class SessionStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class AndroidSessionStorage implements SessionStorage {
  static const _channel = MethodChannel('pe.trako.traktoroute.client/session_v2');
  @override
  Future<String?> read() => _channel.invokeMethod<String>('read');
  @override
  Future<void> write(String value) => _channel.invokeMethod<void>('write', value);
  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}
