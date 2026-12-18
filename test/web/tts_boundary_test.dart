@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts_web.dart';

void main() {
  testWidgets('Speech boundary converts JavaScript values into Dart progress', (
    tester,
  ) async {
    const channel = MethodChannel('tts_boundary_regression');
    FlutterTtsPlugin.channel = channel;
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final plugin = FlutterTtsPlugin();
    expect(plugin.supported, isTrue);
    plugin.utterance.text = 'hello world';
    final event = JSObject()
      ..['charIndex'] = 0.toJS
      ..['name'] = 'word'.toJS;
    final listener = plugin.utterance['onboundary'] as JSFunction;
    listener.callAsFunction(plugin.utterance, event);
    await tester.pump();

    expect(calls.single.method, 'speak.onProgress');
    expect(calls.single.arguments, {
      'text': 'hello world',
      'start': 0,
      'end': 5,
      'word': 'hello',
    });
  });
}
