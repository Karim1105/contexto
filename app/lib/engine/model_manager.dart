import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ModelInfo {
  const ModelInfo(this.id, this.name, this.blurb, this.file, this.url, this.bytes, this.sha256);

  final String id, name, blurb, file, url, sha256;
  final int bytes;

  String get sizeLabel => bytes < 1e9 ? '${(bytes / 1e6).round()} MB' : '${(bytes / 1e9).toStringAsFixed(1)} GB';
}

const catalog = [
  ModelInfo('lite', 'Fast (1.8B)', 'Small and quick. Runs on any laptop and most phones', 'Hy-MT3-1.8B-Q8_0.gguf',
      'https://huggingface.co/tencent/Hy-MT3-1.8B-GGUF/resolve/main/Hy-MT3-1.8B-Q8_0.gguf', 1908528448,
      '03e246991a57d31fe01ac203331e032eabd327ffd0098e570411b811f6119af8'),
  ModelInfo('full', 'Best (7B)', 'The best translations. Needs a graphics card, 16 GB of memory, or a flagship phone',
      'Hy-MT3-7B-Q4_K_M.gguf', 'https://huggingface.co/tencent/Hy-MT3-7B-GGUF/resolve/main/Hy-MT3-7B-Q4_K_M.gguf',
      5145531232, 'e08a5098918c6615e1a84fbe714637237bfdc832e17761bdde4bb65878eb17c9'),
  // Our Egyptian-Arabic fine-tune (LoRA for the 7B). URL/hash filled in once hosted on Hugging Face.
  ModelInfo('egypt', 'Egyptian Arabic add-on', 'Our fine-tune for Egyptian Arabic, used together with the Best model', 'egypt-lora.gguf',
      // v2 adapter (finetune/out/egypt-lora-v2.gguf). URL stays empty until it is uploaded to
      // Hugging Face; until then the add-on can be installed with "Import file".
      '', 83917120, 'fc903bc11591b48d5c69c66372d82d4182b3032b0dadb78a800cdaf20db3f210'),
];

/// Models the user picks as engines (the adapter is an add-on, not an engine).
final engineModels = catalog.where((m) => m.id != 'egypt').toList();

class Hardware {
  Hardware(this.ramGb, this.gpuName, this.vramGb);

  final double ramGb, vramGb;
  final String? gpuName;
  bool get mobile => Platform.isAndroid || Platform.isIOS;

  /// Which models to install, and whether the big one may use the GPU.
  ({List<String> models, bool fullOnGpu, String why}) recommend() {
    final ram = ramGb.round();
    if (mobile) {
      return ramGb >= 10
          ? (models: ['lite', 'full'], fullOnGpu: false, why: '$ram GB of memory: both models fit on this phone.')
          : (models: ['lite'], fullOnGpu: false, why: '$ram GB of memory: the Fast model is the right fit for this phone.');
    }
    if (vramGb >= 5.5) {
      return (
        models: ['lite', 'full'],
        fullOnGpu: true,
        why: 'Your graphics card has ${vramGb.round()} GB of memory, so the Best model runs on it at full speed.'
      );
    }
    if (ramGb >= 15) {
      return (
        models: ['lite', 'full'],
        fullOnGpu: false,
        why: '$ram GB of memory: the Best model runs on the processor (slower, still fully offline).'
      );
    }
    return (models: ['lite'], fullOnGpu: false, why: '$ram GB of memory: the Fast model is the right fit.');
  }

  static Future<Hardware> assess() async {
    var ram = 8.0;
    try {
      if (Platform.isLinux || Platform.isAndroid) {
        final m = RegExp(r'MemTotal:\s+(\d+)').firstMatch(await File('/proc/meminfo').readAsString());
        if (m != null) ram = int.parse(m.group(1)!) / 1048576;
      } else if (Platform.isWindows) {
        final r = await Process.run(
            'powershell', ['-NoProfile', '-Command', '(Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory']);
        ram = int.parse((r.stdout as String).trim()) / 1073741824;
      }
    } catch (_) {}
    String? gpu;
    var vram = 0.0;
    if (!Platform.isAndroid && !Platform.isIOS) {
      LlamaEngine? probe;
      try {
        probe = LlamaEngine(LlamaBackend());
        final devices = await probe.listGpuDevices(probeBackends: const [GpuBackend.vulkan]);
        // Integrated GPUs report shared system RAM as their memory (8 GB on a Ryzen iGPU),
        // which would outrank a real 6 GB card: only dedicated GPUs count as VRAM.
        for (final d in devices.where((d) => d.isDiscreteGpu)) {
          final gb = d.memoryTotalBytes / 1073741824;
          if (gb > vram) (vram, gpu) = (gb, d.description.isNotEmpty ? d.description : d.name);
        }
      } catch (_) {
      } finally {
        await probe?.dispose();
      }
    }
    return Hardware(ram, gpu, vram);
  }
}

class ModelManager {
  ModelManager._(this.dir);

  final Directory dir;

  static Future<ModelManager> open() async {
    final d = Directory(p.join((await getApplicationSupportDirectory()).path, 'models'));
    await d.create(recursive: true);
    return ModelManager._(d);
  }

  String pathOf(ModelInfo m) => p.join(dir.path, m.file);

  bool installed(ModelInfo m) {
    final f = File(pathOf(m));
    return f.existsSync() && (m.bytes == 0 || f.lengthSync() == m.bytes);
  }

  ModelInfo byId(String id) => catalog.firstWhere((m) => m.id == id);

  /// Resumable download with progress (0..1) and SHA-256 verification.
  Future<void> download(ModelInfo m, void Function(double) onProgress, {bool Function()? cancelled}) async {
    if (m.url.isEmpty) throw const FormatException('Not available for download yet: use "Import file"');
    final part = File('${pathOf(m)}.part');
    var have = part.existsSync() ? part.lengthSync() : 0;
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(m.url));
      if (have > 0) req.headers['Range'] = 'bytes=$have-';
      final res = await client.send(req);
      if (res.statusCode == 200) {
        have = 0; // server ignored Range: start over
      } else if (res.statusCode != 206) {
        throw HttpException('HTTP ${res.statusCode}');
      }
      final sink = part.openWrite(mode: have > 0 ? FileMode.append : FileMode.write);
      var got = have;
      try {
        await for (final chunk in res.stream) {
          if (cancelled?.call() ?? false) throw const _Cancelled();
          sink.add(chunk);
          got += chunk.length;
          onProgress(got / m.bytes);
        }
      } finally {
        await sink.close();
      }
    } finally {
      client.close();
    }
    onProgress(1);
    final digest = await Isolate.run(() => _sha256(part.path));
    if (digest != m.sha256) {
      await part.delete();
      throw const FormatException('Download corrupted (checksum mismatch) — please retry');
    }
    await part.rename(pathOf(m));
  }

  /// Offline install: copy a model file the user already has (USB, SD card…).
  Future<void> importFile(ModelInfo m, String source) async {
    final f = File(source);
    if (m.bytes != 0 && f.lengthSync() != m.bytes) throw const FormatException('This file is not the expected model');
    await f.copy(pathOf(m));
  }

  Future<void> remove(ModelInfo m) async {
    for (final f in [File(pathOf(m)), File('${pathOf(m)}.part')]) {
      if (f.existsSync()) await f.delete();
    }
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
  @override
  String toString() => 'Download paused';
}

Future<String> _sha256(String path) async =>
    (await sha256.bind(File(path).openRead()).first).toString();
