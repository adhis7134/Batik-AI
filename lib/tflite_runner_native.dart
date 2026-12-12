import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class TfliteRunner {
  Interpreter? _interpreter;

  bool get isReady => _interpreter != null;

  Future<void> load({
    required Uint8List modelBytes,
    required int inputSize,
    required int numClasses,
  }) async {
    final options = InterpreterOptions()..threads = 4;
    final interpreter = Interpreter.fromBuffer(modelBytes, options: options);
    interpreter.allocateTensors();

    final inShape = interpreter.getInputTensor(0).shape;
    final outShape = interpreter.getOutputTensor(0).shape;
    if (!listEquals(inShape, [1, inputSize, inputSize, 3])) {
      interpreter.close();
      throw StateError(
          'Bentuk input model $inShape, seharusnya [1, $inputSize, $inputSize, 3].');
    }
    if (outShape.length != 2 || outShape[1] != numClasses) {
      interpreter.close();
      throw StateError(
          'Output model $outShape tidak cocok dengan $numClasses label.');
    }
    _interpreter = interpreter;

    // Pemanasan awal dengan buffer input dan output bersih
    final warmupInput = Float32List(inputSize * inputSize * 3);
    run(warmupInput, inputSize, numClasses);
  }

  List<double> run(Float32List input, int inputSize, int numClasses) {
    final inputBuffer =
        input.buffer.asUint8List(input.offsetInBytes, input.lengthInBytes);
    final outputBuffer =
        List.generate(1, (_) => List<double>.filled(numClasses, 0.0));
    _interpreter!.run(inputBuffer, outputBuffer);
    return outputBuffer[0];
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
