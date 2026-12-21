import 'dart:convert';

import 'package:flutter/services.dart';

class Device {
  static const channel = MethodChannel('io.github.andi_0309.easyhof/device');
  static Future<T?> call<T>(String method, [Map<String, dynamic>? args]) =>
      channel.invokeMethod<T>(method, args);
  static Future<Map<String, dynamic>> snapshot({int? revision}) async =>
      Map<String, dynamic>.from(
        jsonDecode(
              await call<String>('snapshot', {'revision': ?revision}) ?? '{}',
            )
            as Map,
      );
  static Future<void> save(Map<String, dynamic> session) async {
    await call('saveSession', {'json': jsonEncode(session)});
  }

  static Future<void> playCue(
    String cue,
    String language, {
    int? seconds,
    bool spoken = false,
  }) async {
    await call('playCue', {
      'cue': cue,
      'language': language,
      'seconds': ?seconds,
      if (spoken) 'spoken': true,
    });
  }
}
