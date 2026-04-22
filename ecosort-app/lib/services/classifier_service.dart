import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class ClassifierService {
  static const String _modelPath = 'assets/models/ecosort_model.tflite';
  static const String _labelsPath = 'assets/models/class_names.txt';
  static const int _inputSize = 224;

  Interpreter? _interpreter;
  List<String> _classNames = [];

  Future<void> init() async {
    _interpreter = await Interpreter.fromAsset(_modelPath);
    final labelsData = await rootBundle.loadString(_labelsPath);
    _classNames = labelsData
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  Future<({String label, double confidence, Map<String, double> scores})>
      classify(File imageFile) async {
    if (_interpreter == null) await init();

    // ── DEBUG: model tensor shapes ──────────────────────────────────────────
    final inputTensor  = _interpreter!.getInputTensor(0);
    final outputTensor = _interpreter!.getOutputTensor(0);
    debugPrint('╔══ CLASSIFIER DEBUG ══════════════════════════════');
    debugPrint('║ class_names.txt order : ${_classNames.asMap().entries.map((e) => '${e.key}=${e.value}').join(', ')}');
    debugPrint('║ Input  tensor shape   : ${inputTensor.shape}  type: ${inputTensor.type}');
    debugPrint('║ Output tensor shape   : ${outputTensor.shape} type: ${outputTensor.type}');
    // ────────────────────────────────────────────────────────────────────────

    final rawBytes = await imageFile.readAsBytes();
    debugPrint('║ Image path           : ${imageFile.path}');
    debugPrint('║ Image bytes length   : ${rawBytes.length}');
    debugPrint('║ Image FNV1a64        : ${_fnv1a64Hex(rawBytes)}');
    debugPrint('║ Image first16 hex    : ${_hexSlice(rawBytes, 0, 16)}');
    debugPrint(
      '║ Image last16 hex     : ${_hexSlice(rawBytes, rawBytes.length - 16, 16)}',
    );
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) throw Exception('Could not decode image.');
    debugPrint('║ Decoded size         : ${decoded.width}x${decoded.height}');

    final resized = img.copyResize(
      decoded,
      width: _inputSize,
      height: _inputSize,
      interpolation: img.Interpolation.linear,
    );
    debugPrint('║ Resized size         : ${resized.width}x${resized.height}');

    final tensorData = _imageToFloat32(resized);
    final input = tensorData.tensor;
    debugPrint(
      '║ Input stats          : min=${tensorData.min.toStringAsFixed(6)} '
      'max=${tensorData.max.toStringAsFixed(6)} '
      'mean=${tensorData.mean.toStringAsFixed(6)}',
    );
    debugPrint(
      '║ First pixel [r,g,b]  : '
      '[${tensorData.firstPixel[0].toStringAsFixed(6)}, '
      '${tensorData.firstPixel[1].toStringAsFixed(6)}, '
      '${tensorData.firstPixel[2].toStringAsFixed(6)}]',
    );

    final outputShape = outputTensor.shape;
    final numClasses = outputShape[1];
    final output = List.filled(numClasses, 0.0).reshape([1, numClasses]);

    _interpreter!.run(input, output);

    final scores = List<double>.from(output[0] as List);

    // ── DEBUG: raw scores from model ────────────────────────────────────────
    debugPrint('║ Raw scores (index → value):');
    for (int i = 0; i < scores.length; i++) {
      final name = i < _classNames.length ? _classNames[i] : 'class_$i';
      debugPrint('║   [$i] $name → ${(scores[i] * 100).toStringAsFixed(2)}%');
    }
    // ────────────────────────────────────────────────────────────────────────

    int topIdx = 0;
    double topScore = scores[0];
    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > topScore) {
        topScore = scores[i];
        topIdx = i;
      }
    }

    final label = topIdx < _classNames.length ? _classNames[topIdx] : 'class_$topIdx';

    // ── DEBUG: final decision ───────────────────────────────────────────────
    debugPrint('║ → Predicted index : $topIdx');
    debugPrint('║ → Predicted label : $label  (${(topScore * 100).toStringAsFixed(2)}%)');
    debugPrint('╚══════════════════════════════════════════════════');
    // ────────────────────────────────────────────────────────────────────────

    final scoreMap = <String, double>{};
    for (int i = 0; i < scores.length; i++) {
      final name = i < _classNames.length ? _classNames[i] : 'class_$i';
      scoreMap[name] = scores[i];
    }

    return (label: label, confidence: topScore, scores: scoreMap);
  }

  ({
    List<List<List<List<double>>>> tensor,
    double min,
    double max,
    double mean,
    List<double> firstPixel,
  }) _imageToFloat32(img.Image image) {
    double minVal = 1.0;
    double maxVal = 0.0;
    double sum = 0.0;
    int count = 0;
    List<double>? firstPixel;

    final tensor = List.generate(1, (_) {
      return List.generate(_inputSize, (y) {
        return List.generate(_inputSize, (x) {
          final pixel = image.getPixel(x, y);
          final rgb = [
pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()
          ];

          if (firstPixel == null && x == 0 && y == 0) {
            firstPixel = [rgb[0], rgb[1], rgb[2]];
          }

          for (final value in rgb) {
            if (value < minVal) minVal = value;
            if (value > maxVal) maxVal = value;
            sum += value;
            count += 1;
          }
          return rgb;
        });
      });
    });

    return (
      tensor: tensor,
      min: minVal,
      max: maxVal,
      mean: count > 0 ? sum / count : 0.0,
      firstPixel: firstPixel ?? [0.0, 0.0, 0.0],
    );
  }

  String _fnv1a64Hex(Uint8List bytes) {
    const int prime = 0x100000001b3;
    const int offset = 0xcbf29ce484222325;
    const int mask = 0xFFFFFFFFFFFFFFFF;
    int hash = offset;
    for (final byte in bytes) {
      hash ^= byte;
      hash = (hash * prime) & mask;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  String _hexSlice(Uint8List bytes, int start, int count) {
    if (bytes.isEmpty) return '';
    final safeStart = start.clamp(0, bytes.length - 1) as int;
    final end = (safeStart + count).clamp(0, bytes.length) as int;
    final sb = StringBuffer();
    for (int i = safeStart; i < end; i++) {
      sb.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
