import 'dart:js_interop';
import 'dart:typed_data';

@JS('batikTflite.loadModel')
external JSPromise<JSBoolean> _jsLoadModel(JSUint8Array modelBytes);

@JS('batikTflite.predict')
external JSFloat64Array _jsPredict(JSFloat32Array input, JSNumber inputSize);

@JS('batikTflite.dispose')
external void _jsDispose();

class TfliteRunner {
  bool _loaded = false;

  bool get isReady => _loaded;

  Future<void> load({
    required Uint8List modelBytes,
    required int inputSize,
    required int numClasses,
  }) async {
    await _jsLoadModel(modelBytes.toJS).toDart;
    _loaded = true;

    // Pemanasan awal dengan buffer input dan output bersih
    final warmupInput = Float32List(inputSize * inputSize * 3);
    final out = run(warmupInput, inputSize, numClasses);
    if (out.length != numClasses) {
      _loaded = false;
      throw StateError(
          'Output model (${out.length}) tidak cocok dengan $numClasses label.');
    }
  }

  List<double> run(Float32List input, int inputSize, int numClasses) {
    final jsOut = _jsPredict(input.toJS, inputSize.toJS);
    return jsOut.toDart;
  }

  void dispose() {
    _loaded = false;
    _jsDispose();
  }
}
