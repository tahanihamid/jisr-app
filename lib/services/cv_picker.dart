import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

// A file the student picked (name + the bytes of the file)
class PickedPdf {
  final String name;
  final Uint8List bytes;
  PickedPdf(this.name, this.bytes);
}

// Opens the file chooser of the browser and gives back the PDF.
// We use the browser's own file input because it works on phones too.
Future<PickedPdf?> pickPdf() {
  final done = Completer<PickedPdf?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'application/pdf,.pdf'
    ..style.display = 'none';
  web.document.body!.append(input);

  void finish(PickedPdf? result, [Object? error]) {
    input.remove();
    if (done.isCompleted) return;
    if (error != null) {
      done.completeError(error);
    } else {
      done.complete(result);
    }
  }

  // reads the chosen file (if something fails we tell the screen)
  Future<void> readFile() async {
    try {
      final files = input.files;
      if (files == null || files.length == 0) {
        finish(null);
        return;
      }
      final file = files.item(0)!;
      final buffer = await file.arrayBuffer().toDart;
      finish(PickedPdf(file.name, buffer.toDart.asUint8List()));
    } catch (e) {
      finish(null, e);
    }
  }

  input.onchange = ((web.Event _) {
    readFile();
  }).toJS;

  // if the student closes the chooser without picking
  input.oncancel = ((web.Event _) => finish(null)).toJS;

  input.click();
  return done.future;
}
