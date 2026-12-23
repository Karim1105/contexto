import 'dart:io';

import 'package:contexto/engine/model_manager.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the first-run screen recommends on desktop machines (these tests run on a desktop).
void main() {
  test('6 GB card: both models, the Best one fully on the card', () {
    final r = Hardware(15.4, 'NVIDIA GeForce RTX 3060 Laptop GPU', 6.0).recommend();
    expect(r.models, ['lite', 'full']);
    expect(r.fullOnGpu, true);
  });

  test('4 GB laptop card (RTX 3050) with 16 GB RAM: Best model partly on the card', () {
    final r = Hardware(15.7, 'NVIDIA GeForce RTX 3050 Laptop GPU', 3.9).recommend();
    expect(r.models, ['lite', 'full']);
    expect(r.fullOnGpu, true);
    expect(r.why, contains('partly'));
  });

  test('4 GB card with 8 GB RAM: Fast model only', () {
    final r = Hardware(7.8, 'NVIDIA GeForce RTX 3050 Laptop GPU', 3.9).recommend();
    expect(r.models, ['lite']);
  });

  test('no card, 16 GB RAM: Best model on the processor', () {
    final r = Hardware(15.6, null, 0).recommend();
    expect(r.models, ['lite', 'full']);
    expect(r.fullOnGpu, false);
  });

  test(
    'assess reads this machine (RAM, graphics card)',
    () async {
      final h = await Hardware.assess();
      final r = h.recommend();
      // ignore: avoid_print
      print('RAM ${h.ramGb.toStringAsFixed(1)} GB, GPU ${h.gpuName} ${h.vramGb.toStringAsFixed(1)} GB '
          '-> ${r.models} gpu=${r.fullOnGpu}: ${r.why}');
      expect(h.ramGb, greaterThan(1));
    },
    skip: Platform.environment['ASSESS'] == null ? 'set ASSESS=1 to run' : false,
  );
}
