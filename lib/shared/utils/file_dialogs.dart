import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';

import '../services/google_drive/drive_crud_client.dart';
import 'platform_helper.dart';

/// Lets the person choose where [bytes] are saved, on phones and on desktop.
///
/// Returns the place, or null when the person cancels. The dialog keeps the
/// extension of [fileName].
Future<String?> saveFileWithDialog({
  required String dialogTitle,
  required String fileName,
  required Uint8List bytes,
}) async {
  if (PlatformHelper.isMobile) {
    return FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(data: bytes, fileName: fileName),
    );
  }
  final extensions = [fileName.split('.').last];
  final place = await FilePicker.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    bytes: bytes,
    darwinOptions: DarwinOptions(saveExtensions: extensions),
    windowsOptions: WindowsOptions(saveExtensions: extensions),
    linuxOptions: LinuxOptions(saveExtensions: extensions),
  );
  return place?.toFilePath();
}

/// The text of a JSON file the person picks, or null when they cancel.
Future<String?> pickJsonFile() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  if (file == null) return null;
  return GoogleDriveCrudClient.decodeBackupBytes(await file.readAsBytes());
}
