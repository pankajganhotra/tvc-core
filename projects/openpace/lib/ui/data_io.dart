import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Share sheet and file picker, behind one door so tests can replace them.
abstract class DataIo {
  /// Opens the share sheet with a GPX file named [fileName].
  Future<void> shareGpx(String fileName, String gpx);

  /// Opens the share sheet with a PNG picture.
  Future<void> sharePicture(String fileName, Uint8List png);

  /// Asks for GPX files and returns their text. Empty if the person cancels.
  Future<List<String>> pickGpx();
}

class PlatformDataIo implements DataIo {
  @override
  Future<void> shareGpx(String fileName, String gpx) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$fileName');
    await f.writeAsString(gpx);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path, mimeType: 'application/gpx+xml')]),
    );
  }

  @override
  Future<void> sharePicture(String fileName, Uint8List png) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$fileName');
    await f.writeAsBytes(png);
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'image/png')]));
  }

  @override
  Future<List<String>> pickGpx() async {
    final r = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
    );
    if (r == null) return const [];
    return [
      for (final f in r.files)
        if (f.bytes != null) utf8.decode(f.bytes!, allowMalformed: true),
    ];
  }
}
