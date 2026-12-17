import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:image/image.dart' as img2;
import 'package:path_provider/path_provider.dart';

/// Local option: set to "N" to stop saving and showing screen previews.
const String kOptionPeerThumbnails = 'peer-thumbnails';

/// "Windows", "Linux", "macOS" or "Android" for the platform string a peer reports.
String peerOsLabel(String platform) {
  switch (platform) {
    case kPeerPlatformWindows:
      return 'Windows';
    case kPeerPlatformLinux:
      return 'Linux';
    case kPeerPlatformMacOS:
      return 'macOS';
    case kPeerPlatformAndroid:
      return 'Android';
    default:
      return platform == kPeerPlatformWebDesktop ? '' : platform;
  }
}

Uint8List? _makeThumb(String pngPath) {
  final src = img2.decodePng(File(pngPath).readAsBytesSync());
  if (src == null) return null;
  final w = src.width > 480 ? 480 : src.width;
  final t = img2.copyResize(src,
      width: w, interpolation: img2.Interpolation.average);
  return Uint8List.fromList(img2.encodeJpg(t, quality: 72));
}

/// Last-seen screen of each device you connected to, kept on this computer only.
/// A preview is saved a few seconds after a session shows its first frame and then
/// refreshed once a minute while the session stays open. Devices you never connected
/// to have no preview (the remote screen can only be seen over a connection).
class PeerThumbnails {
  PeerThumbnails._();
  static final PeerThumbnails instance = PeerThumbnails._();

  /// Changes whenever a preview file is added or replaced.
  final ValueNotifier<int> version = ValueNotifier<int>(0);

  Directory? _dir;
  bool _starting = false;
  StreamSubscription<FileSystemEvent>? _watch;
  Timer? _debounce;
  final Map<String, ({DateTime t, Uint8List b})> _cache = {};

  bool get enabled => bind.mainGetLocalOption(key: kOptionPeerThumbnails) != 'N';

  String _safe(String id) => id.replaceAll(RegExp(r'[^A-Za-z0-9_.@-]'), '_');

  Future<Directory> _ensureDir() async {
    var d = _dir;
    if (d != null) return d;
    final base = await getApplicationSupportDirectory();
    d = Directory('${base.path}${Platform.pathSeparator}thumbs');
    await d.create(recursive: true);
    return _dir = d;
  }

  /// Call once from the window that lists devices; it then refreshes by itself,
  /// also when the session window (another process) writes a new preview.
  void start() {
    if (_starting) return;
    _starting = true;
    () async {
      try {
        final d = await _ensureDir();
        _watch = d.watch().listen((e) {
          if (e.path.endsWith('.jpg')) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 400), () {
              version.value++;
            });
          }
        });
        version.value++;
      } catch (e) {
        debugPrint('thumbnails: $e');
      }
    }();
  }

  /// JPEG bytes of the saved preview, or null.
  Uint8List? bytesFor(String id) {
    final d = _dir;
    if (d == null || !enabled) return null;
    try {
      final f = File('${d.path}${Platform.pathSeparator}${_safe(id)}.jpg');
      final st = f.statSync();
      if (st.type != FileSystemEntityType.file) return null;
      final c = _cache[id];
      if (c != null && c.t == st.modified) return c.b;
      final b = f.readAsBytesSync();
      _cache[id] = (t: st.modified, b: b);
      return b;
    } catch (_) {
      return null;
    }
  }

  Future<void> remove(String id) async {
    try {
      final d = await _ensureDir();
      final f = File('${d.path}${Platform.pathSeparator}${_safe(id)}.jpg');
      if (await f.exists()) await f.delete();
      _cache.remove(id);
      version.value++;
    } catch (_) {}
  }

  Future<void> removeAll() async {
    try {
      final d = await _ensureDir();
      await for (final e in d.list()) {
        if (e is File) await e.delete();
      }
      _cache.clear();
      version.value++;
    } catch (_) {}
  }

  // ---- capture, runs in the session window

  /// Start taking previews for a connected desktop session.
  void startCapture(FFI ffi) {
    final m = ffi.ffiModel;
    m.thumbTimer?.cancel();
    if (!enabled) return;
    var first = true;
    m.thumbTimer = Timer.periodic(const Duration(seconds: 5), (t) {
      // first preview after 5 s, then one every 60 s
      if (!first && t.tick % 12 != 0) return;
      first = false;
      captureNow(ffi);
    });
  }

  Future<void> captureNow(FFI ffi) async {
    final m = ffi.ffiModel;
    if (!enabled || m.thumbPending || m.timerScreenshot != null) return;
    if (m.waitForFirstImage.value) return;
    if (bind.sessionGetCommonSync(
            sessionId: ffi.sessionId,
            key: 'is_screenshot_supported',
            param: '') !=
        'true') {
      return;
    }
    var display = m.pi.currentDisplay;
    if (display == kAllDisplayValue) display = 0;
    m.thumbPending = true;
    bind.sessionTakeScreenshot(sessionId: ffi.sessionId, display: display);
    // never stay blocked if the answer is lost
    Timer(const Duration(seconds: 20), () => m.thumbPending = false);
  }

  /// Called for the "screenshot" event while a preview was requested.
  Future<void> onScreenshotEvent(
      Map<String, dynamic> evt, FFI ffi, String peerId) async {
    final m = ffi.ffiModel;
    m.thumbPending = false;
    if ((evt['msg'] ?? '').toString().isNotEmpty) return;
    try {
      final d = await _ensureDir();
      final tmp = '${d.path}${Platform.pathSeparator}_${_safe(peerId)}.png';
      final err = await bind.sessionHandleScreenshot(
          sessionId: ffi.sessionId, action: '0:$tmp');
      if (err.isNotEmpty) return;
      final jpg = await compute(_makeThumb, tmp);
      try {
        await File(tmp).delete();
      } catch (_) {}
      if (jpg == null) return;
      final out = File('${d.path}${Platform.pathSeparator}${_safe(peerId)}.jpg');
      await out.writeAsBytes(jpg, flush: true);
    } catch (e) {
      debugPrint('thumbnail: $e');
    }
  }
}
