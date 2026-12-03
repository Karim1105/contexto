// ignore_for_file: avoid_print
import 'dart:io';
import 'package:contexto/core/spec.dart';
import 'package:contexto/engine/engines.dart';
import 'package:contexto/engine/model_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:llamadart/llamadart.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  test('app load order: lite on CPU, then full on GPU with adapter', () async {
    if (env['LOG'] == '1') await LlamaLogging.configure(level: LlamaLogLevel.info);
    final spec = await PromptSpec.load();
    if (env['PROBE'] == '1') {
      final h = await Hardware.assess();
      print('probe: ${h.gpuName} ${h.vramGb}');
    }
    print('loading lite');
    final lite = await LocalEngine.load('lite', env['LITE']!, spec, gpu: false);
    print('loading full');
    final full = await LocalEngine.load('full', env['MODEL']!, spec, gpu: true, egyptAdapter: env['ADAPTER']);
    print('loaded both');
    print(await full.translate(const TranslateRequest(src: 'ar-EG', tgt: 'es-ES', preset: 'friendly', text: 'اتفضل اقعد، البيت بيتك.')).join());
    print(await lite.translate(const TranslateRequest(src: 'en', tgt: 'es-ES', preset: 'friendly', text: 'Can you send me the file?')).join());
    await full.dispose(); await lite.dispose();
  }, skip: env['LITE'] == null, timeout: const Timeout(Duration(minutes: 10)));
}
