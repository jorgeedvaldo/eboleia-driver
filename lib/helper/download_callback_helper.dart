import 'dart:isolate';
import 'dart:ui';

/// Port name the screens that show download progress register their [ReceivePort] under.
const String downloaderPortName = 'downloader_send_port';

/// Registered once with `FlutterDownloader.registerCallback` (main.dart). It runs in the
/// downloader's background isolate, so it must be top level and only forward to the UI isolate.
@pragma('vm:entry-point')
void downloaderCallback(String id, int status, int progress) {
  IsolateNameServer.lookupPortByName(downloaderPortName)?.send([id, status, progress]);
}

/// Points [downloaderPortName] at [port], replacing a mapping left by another screen.
void registerDownloaderPort(ReceivePort port) {
  IsolateNameServer.removePortNameMapping(downloaderPortName);
  IsolateNameServer.registerPortWithName(port.sendPort, downloaderPortName);
}
