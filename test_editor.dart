import 'package:flutter/material.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'dart:io';
import 'dart:typed_data';

void main() {
  final editor = ProImageEditor.file(
    File('test'),
    callbacks: ProImageEditorCallbacks(
      onImageEditingComplete: (Uint8List bytes) async {},
      onCloseEditor: (EditorMode p0, ImageGenerationPosition? p1) {},
    ),
  );
}
