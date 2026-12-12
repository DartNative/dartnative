// A check of the plugin on a device, for the plugin's own development.
//
// Only with --dart-define=COMPRESSOR_CHECK=<address>, the address of a folder
// served over plain HTTP that holds the test media below, for example
// http://127.0.0.1:8765 for the iOS simulator and http://10.0.2.2:8765 for
// the Android emulator. The check fetches the media, runs the plugin on it
// and prints one line for each thing it looked at, each starting with
// [CompressorCheck]: PASS, FAIL or NOTE, and DONE with the two counts.
//
// With --dart-define=COMPRESSOR_STRESS=<address> instead, the app compresses
// two videos at once, again and again, for a hot restart in the middle of
// it; see runCompressorStress.
//
// With --dart-define=COMPRESSOR_GALLERY_DENIED=<address>, run when the app's
// permission to add to Photos is refused (iOS), the app saves one picture to
// the gallery and expects false; see runCompressorGalleryDenied.
//
// The gallery cases save one picture and one video to the device's library
// each run. On iOS the check counts the library through PhotoKit, with a
// function of the example app (ios/Runner/AppDelegate.swift), which needs the
// permission to read the library; on Android it prints the names it saved,
// for a look at MediaStore from outside the app.
//
// The media:
//   landscape.jpg  4000x3000
//   portrait.jpg   3000x4000
//   square.jpg     2000x2000
//   turned.jpg     stored 4000x3000 with EXIF orientation 6: shown 3000x4000
//   small.png      800x600
//   photo.heic     4000x3000, HEIC (landscape.jpg saved as HEIC)
//   bands.jpg      4000x3000: red 400 wide at each side, blue between
//   clip.mp4       1920x1080, 6 seconds, with sound, 10.4 MB, 13.9 Mbit/s,
//                  one key frame (at 0)
//   upright.mp4    stored 1920x1080 and turned a quarter: shown 1080x1920,
//                  4 seconds, 10 MB
//   small.mp4      1280x720, 3 seconds, 3.9 MB (under 7 MB)
//   moderate.mp4   1280x720, 20 seconds, 9.1 MB, 3.6 Mbit/s
//   high720.mp4    1280x720, 9 seconds, 9.3 MB, 8.3 Mbit/s
//   low1080.mp4    1920x1080, 45 seconds, 8.8 MB, 1.6 Mbit/s
//   clip.mov       1280x720, 3 seconds, 2.3 MB, a QuickTime file

import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartnative_compressor/dartnative_compressor.dart';

const _address = String.fromEnvironment('COMPRESSOR_CHECK');
const _stressAddress = String.fromEnvironment('COMPRESSOR_STRESS');
const _deniedAddress = String.fromEnvironment('COMPRESSOR_GALLERY_DENIED');

bool get compressorCheckRequested => _address.isNotEmpty;

bool get compressorStressRequested => _stressAddress.isNotEmpty;

bool get compressorGalleryDeniedRequested => _deniedAddress.isNotEmpty;

const _media = [
  'landscape.jpg',
  'portrait.jpg',
  'square.jpg',
  'turned.jpg',
  'small.png',
  'photo.heic',
  'bands.jpg',
  'clip.mp4',
  'upright.mp4',
  'small.mp4',
  'moderate.mp4',
  'high720.mp4',
  'low1080.mp4',
  'clip.mov',
];

Future<void> runCompressorCheck() async {
  final check = _Check();
  try {
    await check.run();
  } catch (e, s) {
    check.fail('the check itself stopped: $e\n$s');
  }
  _say('DONE ${check.passed} passed, ${check.failed} failed');
}

void _say(String line) {
  // ignore: avoid_print
  print('[CompressorCheck] $line');
}

typedef _Picture = ({int width, int height, bool jpeg, int bytes});

Future<Directory> _fetch(String address, List<String> names) async {
  final folder = await Directory.systemTemp.createTemp('compressor_check');
  final client = HttpClient();
  for (final name in names) {
    final request = await client.getUrl(Uri.parse('$address/$name'));
    final response = await request.close();
    if (response.statusCode != 200) {
      throw StateError('$name: HTTP ${response.statusCode} from $address');
    }
    await response.pipe(File('${folder.path}/$name').openWrite());
  }
  client.close();
  return folder;
}

class _Check {
  int passed = 0;
  int failed = 0;
  int _outputs = 0;
  late Directory folder;

  void pass(String what) {
    passed++;
    _say('PASS $what');
  }

  void fail(String what) {
    failed++;
    _say('FAIL $what');
  }

  void note(String what) => _say('NOTE $what');

  void expect(bool holds, String what, [Object? got]) =>
      holds ? pass(what) : fail(got == null ? what : '$what; it gave $got');

  String at(String name) => '${folder.path}/$name';

  String output(String extension) => at('out_${_outputs++}.$extension');

  String get _platform => Platform.isIOS ? 'iOS' : 'Android';

  Future<void> run() async {
    folder = await _fetch(_address, _media);
    note('media fetched on $_platform');
    await _findDataFolder();
    final copiesAtStart = _sourceCopies();
    final workAtStart = _workFiles();
    await _pictures();
    await _squares();
    await _atTheSameMoment();
    await _stills();
    await _videos();
    await _twoAtOnce();
    await _cancelling();
    await _rules();
    await _copies();
    await _outputIsSource();
    await _unwritable();
    await _badFiles();
    await _gallery();
    await _noCopiesLeft();
    await _leftovers(copiesAtStart, workAtStart);
    await _tidy();
  }

  /// Removes the check's folder. A file that goes away while the folder is
  /// removed fails the removal, so it is tried again and what stays is told.
  Future<void> _tidy() async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        await folder.delete(recursive: true);
        if (attempt > 1) note('the check folder went at attempt $attempt');
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
    final left = folder.existsSync()
        ? folder.listSync().map((e) => e.path.split('/').last).join(', ')
        : 'nothing';
    note('the check folder could not be removed; left in it: $left');
  }

  /// What the plugin makes of the picture [name], or null when it says it
  /// could not.
  Future<_Picture?> _compress(
    String name, {
    int quality = 80,
    int? maxDimension,
    CropAspectRatio crop = CropAspectRatio.original,
    CropAnchor anchor = CropAnchor.center,
    double aspectW = 1,
    double aspectH = 1,
    String extension = 'jpg',
    void Function(File file)? keep,
  }) async {
    final file = await DartNativeCompressor.compressImage(
      at(name),
      outputPath: output(extension),
      quality: quality,
      maxDimension: maxDimension,
      cropAspectRatio: crop,
      cropAnchor: anchor,
      aspectRatioWidth: aspectW,
      aspectRatioHeight: aspectH,
    );
    if (file != null) keep?.call(file);
    return file == null ? null : _read(file);
  }

  Future<_Picture> _read(File file) async {
    final info = await DartNativeCompressor.getImageInfo(file);
    final head = await file.openRead(0, 2).first;
    return (
      width: info.width ?? 0,
      height: info.height ?? 0,
      jpeg: head.length == 2 && head[0] == 0xFF && head[1] == 0xD8,
      bytes: await file.length(),
    );
  }

  String _size(_Picture? p) => p == null ? 'nothing' : '${p.width}x${p.height}';

  Future<void> _pictures() async {
    final source = await File(at('landscape.jpg')).length();

    var p = await _compress('landscape.jpg', maxDimension: 1920);
    expect(
      p != null && p.width == 1920 && p.height == 1440,
      'a 4000x3000 picture limited to 1920 is 1920x1440',
      _size(p),
    );
    expect(
      p != null && p.jpeg && p.bytes < source,
      'and it is a JPEG smaller than the file it came from',
      p == null ? 'nothing' : '${p.bytes} bytes from $source',
    );

    p = await _compress('portrait.jpg', maxDimension: 1920);
    expect(
      p != null && p.width == 1440 && p.height == 1920,
      'a 3000x4000 picture limited to 1920 is 1440x1920',
      _size(p),
    );

    p = await _compress('turned.jpg', maxDimension: 1920);
    expect(
      p != null && p.width == 1440 && p.height == 1920,
      'a picture turned by its EXIF orientation comes out upright, '
      '1440x1920',
      _size(p),
    );

    p = await _compress('small.png', maxDimension: 1920);
    expect(
      p != null && p.width == 800 && p.height == 600,
      'a picture smaller than the limit is not made larger',
      _size(p),
    );
    expect(p != null && p.jpeg, 'a PNG comes out as a JPEG');

    p = await _compress('photo.heic', maxDimension: 1920);
    expect(
      p != null && p.width == 1920 && p.height == 1440 && p.jpeg,
      'a 4000x3000 HEIC picture limited to 1920 is a 1920x1440 JPEG',
      _size(p),
    );

    p = await _compress('landscape.jpg', quality: 70);
    expect(
      p != null && p.width == 4000 && p.height == 3000,
      'with no limit the picture keeps its size',
      _size(p),
    );

    final low = await _compress(
      'landscape.jpg',
      quality: 30,
      maxDimension: 1920,
    );
    final high = await _compress(
      'landscape.jpg',
      quality: 95,
      maxDimension: 1920,
    );
    expect(
      low != null && high != null && low.bytes < high.bytes,
      'a lower quality gives a smaller file',
      '${low?.bytes} bytes at 30, ${high?.bytes} at 95',
    );

    final missing = await DartNativeCompressor.compressImage(
      at('none.jpg'),
      outputPath: output('jpg'),
    );
    expect(missing == null, 'a picture that is not there gives null', missing);
  }

  Future<void> _squares() async {
    Future<void> square(String name, String what, {int side = 350}) async {
      final p = await _compress(
        name,
        maxDimension: side,
        crop: CropAspectRatio.square,
      );
      expect(
        p != null && p.width == side && p.height == side,
        'a square of $side from $what is ${side}x$side',
        _size(p),
      );
    }

    await square('square.jpg', 'a square picture');
    await square('landscape.jpg', 'a 4000x3000 picture');
    await square('portrait.jpg', 'a 3000x4000 picture');
    await square('turned.jpg', 'a picture turned by its EXIF orientation');
    await square('photo.heic', 'a 4000x3000 HEIC picture');
    await square('landscape.jpg', 'a 4000x3000 picture', side: 1440);

    final wide = await _compress(
      'landscape.jpg',
      maxDimension: 1280,
      crop: CropAspectRatio.custom,
      aspectW: 16,
      aspectH: 9,
    );
    expect(
      wide != null && wide.width == 1280 && wide.height == 720,
      'a 16:9 cut of 1280 from a 4000x3000 picture is 1280x720',
      _size(wide),
    );

    // bands.jpg is blue in the middle 3200 and red at both sides: a square
    // cut from the middle is blue to its edges, one cut at the left is red
    // at its left edge.
    File? middle;
    final m = await _compress(
      'bands.jpg',
      maxDimension: 350,
      crop: CropAspectRatio.square,
      extension: 'png',
      keep: (f) => middle = f,
    );
    final edges = middle == null ? null : await _edges(middle!);
    expect(
      m != null &&
          m.width == 350 &&
          edges != null &&
          _blue(edges.$1) &&
          _blue(edges.$2),
      'a square is cut from the middle: blue at both edges',
      edges == null ? _size(m) : 'left ${edges.$1}, right ${edges.$2}',
    );

    File? left;
    await _compress(
      'bands.jpg',
      maxDimension: 350,
      crop: CropAspectRatio.square,
      anchor: CropAnchor.centerLeft,
      extension: 'png',
      keep: (f) => left = f,
    );
    final leftEdges = left == null ? null : await _edges(left!);
    expect(
      leftEdges != null && _red(leftEdges.$1) && _blue(leftEdges.$2),
      'a square anchored at the left is cut there: red at its left edge',
      leftEdges == null
          ? 'nothing'
          : 'left ${leftEdges.$1}, right ${leftEdges.$2}',
    );
  }

  /// The colours at the left and right edges, half way down, of a PNG.
  Future<(List<int>, List<int>)?> _edges(File png) async {
    final bytes = await png.readAsBytes();
    final size = _pngSize(bytes);
    if (size == null) return null;
    final y = size.$2 ~/ 2;
    final l = _pngPixel(bytes, 3, y);
    final r = _pngPixel(bytes, size.$1 - 4, y);
    return l == null || r == null ? null : (l, r);
  }

  bool _blue(List<int> c) => c[2] > 180 && c[0] < 90 && c[1] < 90;

  bool _red(List<int> c) => c[0] > 180 && c[1] < 90 && c[2] < 90;

  Future<void> _atTheSameMoment() async {
    // No output path: the plugin names the files itself.
    final limits = [600, 700, 800, 900, 1000, 1100];
    final files = await Future.wait([
      for (final limit in limits)
        DartNativeCompressor.compressImage(
          at('landscape.jpg'),
          quality: 70,
          maxDimension: limit,
        ),
    ]);
    final paths = {
      for (final file in files)
        if (file != null) file.path,
    };
    expect(
      paths.length == limits.length,
      'six pictures compressed at the same moment, named by the plugin, '
          'are six files',
      '${paths.length}',
    );
    final widths = <int>[];
    for (final file in files) {
      widths.add(file == null ? 0 : (await _read(file)).width);
    }
    expect(
      widths.join(',') == limits.join(','),
      'and each has the size it was asked for',
      widths.join(','),
    );
    for (final path in paths) {
      await File(path).delete();
    }

    final stills = await Future.wait([
      for (final ms in [0, 1000, 2000, 3000])
        DartNativeCompressor.getVideoThumbnail(
          File(at('clip.mp4')),
          timeMs: ms,
          maxDimension: 320,
        ),
    ]);
    final stillPaths = {
      for (final file in stills)
        if (file != null) file.path,
    };
    expect(
      stillPaths.length == 4,
      'four still pictures taken at the same moment, named by the plugin, '
          'are four files',
      '${stillPaths.length}',
    );
    for (final path in stillPaths) {
      await File(path).delete();
    }
  }

  Future<File?> _still(String name, {int? timeMs, int? maxDimension}) =>
      DartNativeCompressor.getVideoThumbnail(
        File(at(name)),
        thumbnailPath: output('jpg'),
        timeMs: timeMs,
        maxDimension: maxDimension,
      );

  Future<void> _stills() async {
    final watch = Stopwatch()..start();
    var still = await _still('clip.mp4');
    final took = watch.elapsedMilliseconds;
    var p = still == null ? null : await _read(still);
    expect(
      p != null && p.width == 1920 && p.height == 1080 && p.jpeg,
      'a still picture of a 1920x1080 video is a 1920x1080 JPEG',
      _size(p),
    );
    note('the still took $took ms and is ${p?.bytes} bytes');

    still = await _still('upright.mp4');
    p = still == null ? null : await _read(still);
    expect(
      p != null && p.width == 1080 && p.height == 1920,
      'a still picture of a video turned a quarter is upright, 1080x1920',
      _size(p),
    );

    // clip.mp4 has a single key frame, at 0: a still that snaps to a key
    // frame is the first picture wherever it is asked for.
    final first = await _still('clip.mp4');
    final at3000 = await _still('clip.mp4', timeMs: 3000);
    final again = await _still('clip.mp4', timeMs: 3000);
    final next = await _still('clip.mp4', timeMs: 3034);
    final a = at3000 == null ? null : await at3000.readAsBytes();
    expect(
      first != null && a != null && !_same(await first.readAsBytes(), a),
      'a still picture at 3 seconds is another picture than the first one',
    );
    expect(
      a != null && next != null && !_same(a, await next.readAsBytes()),
      'stills at 3000 and 3034 ms, one frame apart, are two pictures: '
      'the exact frame, not the key frame before it',
    );
    expect(
      a != null && again != null && _same(a, await again.readAsBytes()),
      'and the still at 3000 ms taken twice is the same picture',
    );

    final past = await _still('clip.mp4', timeMs: 60000);
    expect(past != null, 'a place past the end still gives a picture');

    still = await _still('clip.mp4', maxDimension: 640);
    p = still == null ? null : await _read(still);
    expect(
      p != null && p.width == 640 && p.height == 360,
      'a still limited to 640 from a 1920x1080 video is 640x360',
      _size(p),
    );

    still = await _still('upright.mp4', timeMs: 2000, maxDimension: 640);
    p = still == null ? null : await _read(still);
    expect(
      p != null && p.width == 360 && p.height == 640,
      'a still limited to 640 from a video turned a quarter is 360x640',
      _size(p),
    );

    still = await _still('clip.mp4', maxDimension: 4000);
    p = still == null ? null : await _read(still);
    expect(
      p != null && p.width == 1920 && p.height == 1080,
      'a still limit larger than the video does not make it larger',
      _size(p),
    );

    final missing = await _still('none.mp4');
    expect(missing == null, 'a video that is not there gives null', missing);
  }

  bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<bool> _sameFile(File a, String b) async =>
      _same(await a.readAsBytes(), await File(b).readAsBytes());

  /// Megabits a second of [file], sound included.
  Future<double> _megabits(File file) async {
    final info = await DartNativeCompressor.getVideoInfo(file);
    final seconds = (info.duration ?? 0) / 1000;
    return seconds == 0 ? 0 : await file.length() * 8 / seconds / 1000000;
  }

  Future<File?> _video(
    String name, {
    String extension = 'mp4',
    VideoQuality quality = VideoQuality.p720,
    int bitRate = 3,
    void Function(double)? onProgress,
    void Function(String)? onId,
  }) =>
      DartNativeCompressor.compressVideo(
        File(at(name)),
        outputPath: output(extension),
        quality: quality,
        customBitRate: bitRate,
        onProgress: onProgress,
        onCompressionIdGenerated: onId,
      ).timeout(
        const Duration(minutes: 3),
        onTimeout: () {
          fail('$name: no answer within 3 minutes');
          return null;
        },
      );

  bool _rising(List<double> progress) {
    for (var i = 1; i < progress.length; i++) {
      if (progress[i] < progress[i - 1]) return false;
    }
    return progress.length >= 3 && progress.first >= 0 && progress.last <= 1;
  }

  Future<void> _videos() async {
    final source = await File(at('clip.mp4')).length();
    final progress = <double>[];
    final watch = Stopwatch()..start();
    final smaller = await _video('clip.mp4', onProgress: progress.add);
    final took = watch.elapsedMilliseconds;
    expect(smaller != null, 'a 1920x1080 video of 6 seconds is compressed');
    if (smaller != null) {
      final info = await DartNativeCompressor.getVideoInfo(smaller);
      final bytes = await smaller.length();
      final seconds = (info.duration ?? 0) / 1000;
      expect(
        info.width == 1280 && info.height == 720,
        'asked for 720p, it is 1280x720',
        '${info.width}x${info.height}',
      );
      expect(
        (seconds - 6).abs() < 0.3,
        'it is still 6 seconds long',
        '$seconds s',
      );
      expect(
        bytes < source,
        'it is smaller than the file it came from',
        '$bytes bytes from $source',
      );
      final megabits = await _megabits(smaller);
      if (Platform.isIOS) {
        // The original package's iOS bit rate: width x height x 25 x 0.07,
        // 1.61 Mbit a second asked for 1280x720; the app's cap is not read.
        // On this short, noisy clip the encoder goes over what it is asked;
        // the high720 case below holds the bit rate to its number.
        note(
          'asked for 1.61 Mbit a second for the picture (the original '
          'iOS formula), the whole file is ${megabits.toStringAsFixed(2)} '
          'Mbit a second with its sound',
        );
      } else {
        expect(
          megabits < 3.6,
          'asked for 3 Mbit a second at most, it is under 3.6 with its sound',
          megabits.toStringAsFixed(2),
        );
      }
      note(
        'the video took $took ms: $source bytes to $bytes, '
        '${megabits.toStringAsFixed(2)} Mbit a second',
      );
    }
    expect(
      _rising(progress),
      'its progress was told at least three times, never went back and '
          'stayed between 0 and 1',
      '${progress.length} reports, '
          '${progress.isEmpty ? 'none' : '${progress.first} to ${progress.last}'}',
    );

    final upright = await _video('upright.mp4');
    if (upright == null) {
      fail('a video turned a quarter is compressed');
    } else {
      final info = await DartNativeCompressor.getVideoInfo(upright);
      expect(
        info.width == 720 && info.height == 1280,
        'a video turned a quarter comes out upright, 720x1280',
        '${info.width}x${info.height}, rotation ${info.rotation}',
      );
    }

    final missing = await _video('none.mp4');
    expect(missing == null, 'a video that is not there gives null', missing);
  }

  Future<void> _twoAtOnce() async {
    // No output path: the plugin names the files itself.
    final first = <double>[];
    final second = <double>[];
    final both = await Future.wait([
      DartNativeCompressor.compressVideo(
        File(at('clip.mp4')),
        quality: VideoQuality.p480,
        customBitRate: 2,
        onProgress: first.add,
      ),
      DartNativeCompressor.compressVideo(
        File(at('upright.mp4')),
        quality: VideoQuality.p480,
        customBitRate: 2,
        onProgress: second.add,
      ),
    ]).timeout(const Duration(minutes: 3), onTimeout: () => [null, null]);
    final paths = {
      for (final file in both)
        if (file != null) file.path,
    };
    expect(
      paths.length == 2,
      'two videos compressed at the same moment, named by the plugin, are '
          'two files',
      '${paths.length}',
    );
    if (both[0] != null && both[1] != null) {
      final a = await DartNativeCompressor.getVideoInfo(both[0]!);
      final b = await DartNativeCompressor.getVideoInfo(both[1]!);
      expect(
        ((a.duration ?? 0) - 6000).abs() < 300 &&
            ((b.duration ?? 0) - 4000).abs() < 300,
        'and each is its own video, 6 and 4 seconds long',
        '${a.duration} and ${b.duration} ms',
      );
      expect(
        (a.width ?? 0) > (a.height ?? 0) && (b.height ?? 0) > (b.width ?? 0),
        'the first one is landscape and the second upright',
        '${a.width}x${a.height} and ${b.width}x${b.height}',
      );
    }
    expect(
      _rising(first) && _rising(second),
      'and each told its own progress, rising, at least three times',
      '${first.length} and ${second.length} reports',
    );
    for (final path in paths) {
      await File(path).delete();
    }
  }

  Future<void> _cancelling() async {
    String? id;
    final started = Completer<void>();
    final out = output('mp4');
    final running = DartNativeCompressor.compressVideo(
      File(at('clip.mp4')),
      outputPath: out,
      quality: VideoQuality.p720,
      customBitRate: 3,
      onCompressionIdGenerated: (v) => id = v,
      onProgress: (p) {
        if (p >= 0.1 && !started.isCompleted) started.complete();
      },
    );
    expect(id != null, 'a compression gives its id before it starts');
    expect(
      id != null &&
          DartNativeCompressor.getActiveCompressions().contains(id) &&
          DartNativeCompressor.getLastCompressionId() == id,
      'and is listed as running, and as the last one started',
    );
    await started.future.timeout(const Duration(minutes: 2), onTimeout: () {});
    final cancelled =
        id != null && await DartNativeCompressor.cancelVideoCompression(id!);
    expect(cancelled, 'cancelling it by its id while it runs says true');
    final result = await running.timeout(
      const Duration(minutes: 2),
      onTimeout: () => File('timeout'),
    );
    expect(
      result == null,
      'and the compression gives null',
      result?.path == 'timeout' ? 'no answer in 2 minutes' : result?.path,
    );
    expect(!File(out).existsSync(), 'and leaves no file at its output path');
    expect(
      id != null &&
          !await DartNativeCompressor.cancelVideoCompression(id!) &&
          !DartNativeCompressor.getActiveCompressions().contains(id),
      'cancelling it again says false, and it is no longer listed',
    );
    expect(
      !await DartNativeCompressor.cancelVideoCompression('no such id'),
      'cancelling an id that never ran says false',
    );

    // Two at once, both encoding, one of them cancelled: only that one
    // stops.
    String? firstId;
    final firstStarted = Completer<void>();
    final secondStarted = Completer<void>();
    var secondEnded = false;
    final secondOut = output('mp4');
    final a = DartNativeCompressor.compressVideo(
      File(at('clip.mp4')),
      outputPath: output('mp4'),
      quality: VideoQuality.p720,
      customBitRate: 3,
      onCompressionIdGenerated: (v) => firstId = v,
      onProgress: (p) {
        if (p >= 0.1 && !firstStarted.isCompleted) firstStarted.complete();
      },
    );
    final b = DartNativeCompressor.compressVideo(
      File(at('upright.mp4')),
      outputPath: secondOut,
      quality: VideoQuality.p720,
      customBitRate: 3,
      onProgress: (p) {
        if (p >= 0.1 && !secondStarted.isCompleted) secondStarted.complete();
      },
    ).whenComplete(() => secondEnded = true);
    await Future.wait([
      firstStarted.future,
      secondStarted.future,
    ]).timeout(const Duration(minutes: 2), onTimeout: () => const []);
    expect(
      firstId != null && firstStarted.isCompleted && !secondEnded,
      'two videos are encoding at once, the second not yet at its end',
    );
    if (firstId != null) {
      await DartNativeCompressor.cancelVideoCompression(firstId!);
    }
    final ra = await a.timeout(
      const Duration(minutes: 2),
      onTimeout: () => File('timeout'),
    );
    final rb = await b.timeout(
      const Duration(minutes: 3),
      onTimeout: () => File('timeout'),
    );
    expect(
      ra == null,
      'of two running at once, the one cancelled gives null',
      ra?.path,
    );
    final rbInfo = rb == null || rb.path == 'timeout'
        ? null
        : await DartNativeCompressor.getVideoInfo(rb);
    expect(
      rb != null &&
          rb.path == secondOut &&
          rbInfo != null &&
          rbInfo.width == 720 &&
          rbInfo.height == 1280 &&
          ((rbInfo.duration ?? 0) - 4000).abs() < 300,
      'and the other one goes on to its end: a 720x1280 video of 4 seconds '
      'at its output path',
      rb == null
          ? 'null'
          : rbInfo == null
              ? rb.path.split('/').last
              : '${rbInfo.width}x${rbInfo.height}, ${rbInfo.duration} ms',
    );

    // cancelAllCompressions stops every one running.
    final xStarted = Completer<void>();
    final yStarted = Completer<void>();
    void Function(double) startedAt(Completer<void> c) => (double p) {
          if (p >= 0.1 && !c.isCompleted) c.complete();
        };
    final x = DartNativeCompressor.compressVideo(
      File(at('clip.mp4')),
      outputPath: output('mp4'),
      quality: VideoQuality.p720,
      customBitRate: 3,
      onProgress: startedAt(xStarted),
    );
    final y = DartNativeCompressor.compressVideo(
      File(at('upright.mp4')),
      outputPath: output('mp4'),
      quality: VideoQuality.p720,
      customBitRate: 3,
      onProgress: startedAt(yStarted),
    );
    await Future.wait([
      xStarted.future,
      yStarted.future,
    ]).timeout(const Duration(minutes: 2), onTimeout: () => const []);
    await DartNativeCompressor.cancelAllCompressions();
    final both = await Future.wait([x, y]).timeout(
      const Duration(minutes: 2),
      onTimeout: () => [File('timeout'), File('timeout')],
    );
    expect(
      both[0] == null &&
          both[1] == null &&
          DartNativeCompressor.getActiveCompressions().isEmpty,
      'cancelAllCompressions stops both of two running, and none is listed',
      both.map((f) => f?.path.split('/').last).join(', '),
    );
  }

  Future<void> _rules() async {
    final small = await _video('small.mp4');
    expect(
      small != null && await _sameFile(small, at('small.mp4')),
      'an MP4 under 7 MB is given back as it is',
    );

    final moderate = await _video('moderate.mp4');
    expect(
      moderate != null && await _sameFile(moderate, at('moderate.mp4')),
      'an MP4 of 9 MB that fits 720p at 3.6 Mbit a second is given back as '
      'it is',
    );

    final high = await _video('high720.mp4');
    if (high == null) {
      fail('an MP4 that fits 720p at 8.3 Mbit a second is encoded again');
    } else {
      final info = await DartNativeCompressor.getVideoInfo(high);
      final megabits = await _megabits(high);
      expect(
        !await _sameFile(high, at('high720.mp4')) &&
            info.width == 1280 &&
            info.height == 720,
        'an MP4 that fits 720p at 8.3 Mbit a second is encoded again at '
            '1280x720',
        '${info.width}x${info.height}',
      );
      if (Platform.isIOS) {
        expect(
          megabits < 2.0,
          'at the original iOS bit rate, under 2.0 Mbit a second with sound',
          megabits.toStringAsFixed(2),
        );
      } else {
        note(
          'at ${megabits.toStringAsFixed(2)} Mbit a second with sound, '
          'asked for 3 (round(1280 x 720 x 3.5 / 1M) = 3, between 2 and 3)',
        );
      }
    }

    // The same outcome on both platforms: encoding it again would make it
    // larger.
    final low = await _video('low1080.mp4');
    final lowInfo =
        low == null ? null : await DartNativeCompressor.getVideoInfo(low);
    expect(
      low != null &&
          low.path != at('low1080.mp4') &&
          await _sameFile(low, at('low1080.mp4')),
      'an MP4 of 8.8 MB at 1.6 Mbit a second that does not fit 720p is '
      'given back as it is, a copy still 1920x1080',
      lowInfo == null
          ? 'nothing'
          : '${lowInfo.width}x${lowInfo.height}, '
              '${await low!.length()} bytes',
    );

    final mov = await _video('clip.mov');
    expect(
      mov != null && !await _sameFile(mov, at('clip.mov')) && await _isMp4(mov),
      'a video that is not an MP4 (a small QuickTime file) is always '
      'converted to MP4',
    );
    final movInfo =
        mov == null ? null : await DartNativeCompressor.getVideoInfo(mov);
    expect(
      movInfo != null &&
          movInfo.width == 1280 &&
          movInfo.height == 720 &&
          ((movInfo.duration ?? 0) - 3000).abs() < 300,
      'and keeps its 1280x720 and its 3 seconds',
      movInfo == null
          ? 'nothing'
          : '${movInfo.width}x${movInfo.height}, ${movInfo.duration} ms',
    );

    final movNamed = await _video('clip.mov', extension: 'mov');
    if (Platform.isIOS) {
      expect(
        movNamed != null && movNamed.path.endsWith('.mp4'),
        'on iOS a converted video asked to be written as .mov is written '
        'as .mp4, as the original did, and the file returned has that name',
        movNamed?.path.split('/').last,
      );
    } else {
      expect(
        movNamed != null && movNamed.path.endsWith('.mov'),
        'on Android a converted video is written at the output path asked '
        'for',
        movNamed?.path.split('/').last,
      );
    }

    final underTwo = await _video('high720.mp4', bitRate: 1);
    if (Platform.isIOS) {
      expect(
        underTwo != null,
        'on iOS a bit rate cap under 2 is not read: the video is encoded',
      );
    } else {
      expect(
        underTwo == null,
        'on Android a bit rate cap under 2 gives null, as the original '
        'answered it with an error, and does not hang',
      );
    }
  }

  /// A video given back as it is is a copy, never the file passed in, so
  /// the app can delete what it gets and the user's video stays.
  Future<void> _copies() async {
    final source = File(at('small.mp4'));
    final sourceBytes = await source.readAsBytes();
    final out = output('mp4');
    final named = await DartNativeCompressor.compressVideo(
      source,
      outputPath: out,
      quality: VideoQuality.p720,
    ).timeout(const Duration(minutes: 2), onTimeout: () => null);
    expect(
      named != null &&
          named.path == out &&
          named.path != source.path &&
          await _sameFile(named, source.path),
      'a video given back as it is comes back as a copy at the output path '
      'asked for',
      named?.path.split('/').last,
    );
    await named?.delete();
    expect(
      source.existsSync() && _same(await source.readAsBytes(), sourceBytes),
      'and deleting that copy leaves the video it came from as it was',
    );

    final moderate = File(at('moderate.mp4'));
    final moderateBytes = await moderate.length();
    final unnamed = await DartNativeCompressor.compressVideo(
      moderate,
      quality: VideoQuality.p720,
    ).timeout(const Duration(minutes: 2), onTimeout: () => null);
    expect(
      unnamed != null &&
          unnamed.path != moderate.path &&
          await _sameFile(unnamed, moderate.path),
      'with no output path it comes back as a copy the plugin names, not '
      'as the video passed in',
      unnamed?.path.split('/').last,
    );
    await unnamed?.delete();
    expect(
      moderate.existsSync() && await moderate.length() == moderateBytes,
      'and deleting it leaves the video passed in',
    );
  }

  // ── What the video encoder leaves in the app's folders (Android) ──────────

  /// The app's data folder on Android, where the video encoder copies a
  /// video it is given: the parent of the cache folder the plugin names its
  /// files in.
  Directory? _dataFolder;

  Future<void> _findDataFolder() async {
    if (!Platform.isAndroid) return;
    final named = await DartNativeCompressor.compressImage(
      at('small.png'),
      maxDimension: 100,
    );
    if (named == null) return;
    _dataFolder = named.parent.parent;
    await named.delete();
  }

  /// The copies of videos the encoder made in the app's data folder: files
  /// named with digits only, the time it made them.
  Set<String> _sourceCopies() {
    final data = _dataFolder;
    if (data == null || !data.existsSync()) return {};
    return {
      for (final e in data.listSync())
        if (e is File && RegExp(r'^\d+$').hasMatch(e.path.split('/').last))
          e.path.split('/').last,
    };
  }

  /// The encoder's working files in the app's files folder.
  Set<String> _workFiles() {
    final data = _dataFolder;
    final files = data == null ? null : Directory('${data.path}/files');
    if (files == null || !files.existsSync()) return {};
    return {
      for (final e in files.listSync())
        if (e is File && e.path.split('/').last.startsWith('dncompress_'))
          e.path.split('/').last,
    };
  }

  /// An output path that is the source's own path is refused: the call gives
  /// null and the source is left as it was, byte for byte.
  Future<void> _outputIsSource() async {
    final small = File(at('small.mp4'));
    final smallBytes = await small.readAsBytes();
    final a = await DartNativeCompressor.compressVideo(
      small,
      outputPath: small.path,
      quality: VideoQuality.p720,
    ).timeout(const Duration(minutes: 2), onTimeout: () => File('timeout'));
    expect(
      a == null && _same(await small.readAsBytes(), smallBytes),
      'a video that needs no compression, asked to be written at its own '
      'path, gives null and is left as it was',
      a?.path.split('/').last,
    );

    final high = File(at('high720.mp4'));
    final highBytes = await high.readAsBytes();
    final b = await DartNativeCompressor.compressVideo(
      high,
      outputPath: '${folder.path}/./high720.mp4',
      quality: VideoQuality.p720,
    ).timeout(const Duration(minutes: 2), onTimeout: () => File('timeout'));
    expect(
      b == null && _same(await high.readAsBytes(), highBytes),
      'a video that would be encoded, asked to be written at its own path '
      'spelt another way, gives null and is left as it was',
      b?.path.split('/').last,
    );

    final picture = File(at('landscape.jpg'));
    final pictureBytes = await picture.readAsBytes();
    final c = await DartNativeCompressor.compressImage(
      picture.path,
      outputPath: picture.path,
      maxDimension: 1920,
    );
    expect(
      c == null && _same(await picture.readAsBytes(), pictureBytes),
      'a picture asked to be written at its own path gives null and is left '
      'as it was',
      c?.path.split('/').last,
    );

    final clip = File(at('clip.mp4'));
    final clipBytes = await clip.readAsBytes();
    final d = await DartNativeCompressor.getVideoThumbnail(
      clip,
      thumbnailPath: clip.path,
    );
    expect(
      d == null && _same(await clip.readAsBytes(), clipBytes),
      'a still asked to be written over its video gives null and the video '
      'is left as it was',
      d?.path.split('/').last,
    );
  }

  /// A video whose result cannot be written (its output path is inside a
  /// file) gives null, and the app goes on.
  Future<void> _unwritable() async {
    final failed = await DartNativeCompressor.compressVideo(
      File(at('clip.mov')),
      outputPath: '${at('small.png')}/out.mp4',
      quality: VideoQuality.p720,
    ).timeout(const Duration(minutes: 2), onTimeout: () => File('timeout'));
    expect(
      failed == null,
      'a video whose output path cannot be written gives null and the app '
      'goes on',
      failed?.path.split('/').last,
    );
    final after = await _video('small.mp4');
    expect(after != null, 'and the next compression works');
    await after?.delete();
  }

  /// Files that are not good videos give an answer, and the app goes on: a
  /// picture named .mp4, and a video cut short in the middle (its header
  /// whole, half of its data missing), as a download that stopped leaves it.
  Future<void> _badFiles() async {
    final fake = File(at('fake.mp4'));
    await File(at('landscape.jpg')).copy(fake.path);
    final a = await DartNativeCompressor.compressVideo(fake,
            outputPath: output('mp4'), quality: VideoQuality.p720)
        .timeout(const Duration(minutes: 2), onTimeout: () => File('timeout'));
    expect(a == null, 'a file named .mp4 that holds no video gives null',
        a?.path.split('/').last);

    final whole = await File(at('clip.mov')).readAsBytes();
    final cut = File(at('cut.mov'));
    await cut.writeAsBytes(whole.sublist(0, whole.length ~/ 2));
    final out = output('mp4');
    final outName = out.split('/').last;
    final workBefore = _workFiles();
    final b = await DartNativeCompressor.compressVideo(cut,
            outputPath: out, quality: VideoQuality.p720)
        .timeout(const Duration(minutes: 2), onTimeout: () => File('timeout'));
    final answered = b?.path != 'timeout';
    expect(answered,
        'a video cut short in the middle gives an answer within 2 minutes');
    // The decoder may stop at the cut and end the video there, or fail: both
    // are right, as long as a file given is a video that can be read.
    final info = b == null || !answered
        ? null
        : await DartNativeCompressor.getVideoInfo(b);
    expect(
        answered &&
            (b == null ||
                (info != null &&
                    (info.width ?? 0) > 0 &&
                    (info.height ?? 0) > 0 &&
                    (info.duration ?? 0) > 0)),
        'and the answer is null, or a video that can be read, with a picture '
        'and a length',
        b == null
            ? 'null'
            : info == null
                ? b.path.split('/').last
                : '${info.width}x${info.height}, ${info.duration} ms');
    note('a video cut short in the middle gave '
        '${b == null ? 'null' : 'a file of ${info?.duration} ms'}');
    final beside = folder
        .listSync()
        .map((e) => e.path.split('/').last)
        .where((n) => n.startsWith(outName) && n != outName)
        .toList();
    final work = _workFiles().difference(workBefore);
    expect(
        beside.isEmpty && work.isEmpty,
        'and no working file of the writer is left, beside the output or in '
            'the app folders',
        '${beside.length} beside the output, ${work.length} in the app folders');
    if (answered) await b?.delete();
    final next = await _video('clip.mov');
    expect(next != null, 'and the next video encoded after it comes out');
    await next?.delete();
  }

  // ── The gallery ────────────────────────────────────────────────────────────

  /// What saveToGallery answered, or a note that it did not answer.
  Future<Object?> _save(File file, String mediaType) =>
      DartNativeCompressor.saveToGallery(file, mediaType: mediaType)
          .then<Object?>((v) => v)
          .timeout(const Duration(minutes: 1),
              onTimeout: () => 'no answer within a minute');

  /// A picture and a video saved answer true and are in the library after;
  /// a file that is not media and a file that is not there answer false.
  Future<void> _gallery() async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final picture = await File(at('square.jpg')).copy(at('dncheck_$stamp.jpg'));
    final video = await File(at('small.mp4')).copy(at('dncheck_$stamp.mp4'));
    final pictures = _libraryCount(video: false);
    final videos = _libraryCount(video: true);
    if (Platform.isIOS && (pictures == null || videos == null)) {
      note('the photo library cannot be read: its counts are not checked');
    }

    final p = await _save(picture, 'image');
    expect(p == true, 'a picture saved to the gallery answers true', p);
    final v = await _save(video, 'video');
    expect(v == true, 'a video saved to the gallery answers true', v);
    final afterPictures = _libraryCount(video: false);
    final afterVideos = _libraryCount(video: true);
    if (Platform.isIOS) {
      expect(
          pictures != null &&
              videos != null &&
              afterPictures == pictures + 1 &&
              afterVideos == videos + 1,
          'and the photo library holds one picture and one video more',
          '$pictures to $afterPictures pictures, $videos to $afterVideos '
              'videos');
    } else {
      note('GALLERY_SAVED dncheck_$stamp.jpg dncheck_$stamp.mp4');
    }

    final text = File(at('dncheck_$stamp.txt'))
      ..writeAsStringSync('not a picture');
    final t = await _save(text, 'image');
    expect(t == false, 'a file that is not a picture answers false', t);
    final m = await _save(File(at('none.jpg')), 'image');
    expect(m == false, 'a file that is not there answers false', m);
    if (Platform.isIOS) {
      expect(
          _libraryCount(video: false) == afterPictures &&
              _libraryCount(video: true) == afterVideos,
          'and neither adds anything to the photo library');
    }
  }

  /// After a compression that ends well, one that fails and one that is
  /// cancelled, the copy the encoder made of the video is gone.
  Future<void> _noCopiesLeft() async {
    if (!Platform.isAndroid) return;
    if (_dataFolder == null) {
      fail('the app data folder could not be found');
      return;
    }

    var before = _sourceCopies();
    final done = await _video('clip.mov');
    var added = _sourceCopies().difference(before);
    expect(
      done != null && added.isEmpty,
      'a video encoded to its end leaves no copy of itself in the app '
          'data folder',
      '${done == null ? 'no result' : 'a result'}, ${added.length} copies',
    );
    await done?.delete();

    before = _sourceCopies();
    final failed = await DartNativeCompressor.compressVideo(
      File(at('clip.mov')),
      outputPath: '${at('small.png')}/out.mp4',
      quality: VideoQuality.p720,
    ).timeout(const Duration(minutes: 2), onTimeout: () => File('timeout'));
    added = _sourceCopies().difference(before);
    expect(
      failed == null && added.isEmpty,
      'a video whose result cannot be written gives null and leaves no '
          'copy of itself',
      '${failed?.path.split('/').last ?? 'null'}, ${added.length} copies',
    );

    before = _sourceCopies();
    String? id;
    final started = Completer<void>();
    final running = DartNativeCompressor.compressVideo(
      File(at('clip.mp4')),
      outputPath: output('mp4'),
      quality: VideoQuality.p720,
      customBitRate: 3,
      onCompressionIdGenerated: (v) => id = v,
      onProgress: (p) {
        if (p >= 0.1 && !started.isCompleted) started.complete();
      },
    );
    await started.future.timeout(const Duration(minutes: 2), onTimeout: () {});
    final whileRunning = _sourceCopies().difference(before);
    expect(
      whileRunning.length == 1,
      'while a video is encoded, the encoder has one copy of it in the app '
          'data folder',
      '${whileRunning.length}',
    );
    if (id != null) await DartNativeCompressor.cancelVideoCompression(id!);
    final cancelled = await running.timeout(
      const Duration(minutes: 2),
      onTimeout: () => File('timeout'),
    );
    added = _sourceCopies().difference(before);
    expect(
      cancelled == null && added.isEmpty,
      'a video cancelled while it is encoded gives null and leaves no copy '
          'of itself',
      '${cancelled?.path.split('/').last ?? 'null'}, ${added.length} copies',
    );
  }

  Future<bool> _isMp4(File file) async {
    final head = await file.openRead(0, 12).first;
    if (head.length < 12) return false;
    final box = String.fromCharCodes(head.sublist(4, 8));
    final brand = String.fromCharCodes(head.sublist(8, 12));
    return box == 'ftyp' && brand != 'qt  ';
  }

  /// What every video of the check left in the app's own folders (Android
  /// only), against what was there when it began.
  Future<void> _leftovers(
    Set<String> copiesAtStart,
    Set<String> workAtStart,
  ) async {
    if (!Platform.isAndroid || _dataFolder == null) return;
    final copies = _sourceCopies().difference(copiesAtStart);
    final work = _workFiles().difference(workAtStart);
    expect(
      copies.isEmpty && work.isEmpty,
      'after every video of the check, no copy of a video and no working '
          'file of the encoder is left in the app folders',
      '${copies.length} copies, ${work.length} working files',
    );
    if (copiesAtStart.isNotEmpty) {
      note(
        '${copiesAtStart.length} copies made by an earlier version of the '
        'plugin were in the app data folder before the check',
      );
    }
  }
}

/// How many pictures (or, with [video], videos) the photo library holds, on
/// iOS, through the example app's PhotoKit function; null elsewhere, or when
/// the app may not read the library.
int? _libraryCount({required bool video}) {
  if (!Platform.isIOS) return null;
  try {
    final count = DynamicLibrary.process()
        .lookupFunction<Int32 Function(Int32), int Function(int)>(
            'DNCompressorCheckPhotoCount');
    final n = count(video ? 1 : 0);
    return n < 0 ? null : n;
  } catch (_) {
    return null;
  }
}

/// Run with the app's permission to add to Photos refused: saving a picture
/// answers false.
Future<void> runCompressorGalleryDenied() async {
  final check = _Check();
  try {
    check.folder = await _fetch(_deniedAddress, ['square.jpg']);
    final picture = File('${check.folder.path}/square.jpg');
    final answer = await check._save(picture, 'image');
    check.expect(
        answer == false,
        'with the permission to add to Photos refused, a picture saved answers '
        'false',
        answer);
    await check._tidy();
  } catch (e, s) {
    check.fail('the check itself stopped: $e\n$s');
  }
  _say('DONE ${check.passed} passed, ${check.failed} failed');
}

// ── A small PNG reader, for a colour at a point ──────────────────────────────

int _u32(List<int> b, int o) =>
    (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

(int, int)? _pngSize(Uint8List b) {
  if (b.length < 24 || b[1] != 0x50 || b[2] != 0x4E || b[3] != 0x47) {
    return null;
  }
  return (_u32(b, 16), _u32(b, 20));
}

/// The red, green and blue at ([px], [py]) of an 8-bit, not interlaced RGB
/// or RGBA PNG.
List<int>? _pngPixel(Uint8List b, int px, int py) {
  var o = 8;
  var w = 0, depth = 0, type = 0, interlace = 0;
  final idat = BytesBuilder();
  while (o + 8 <= b.length) {
    final len = _u32(b, o);
    final t = String.fromCharCodes(b.sublist(o + 4, o + 8));
    final d = o + 8;
    if (t == 'IHDR') {
      w = _u32(b, d);
      depth = b[d + 8];
      type = b[d + 9];
      interlace = b[d + 12];
    } else if (t == 'IDAT') {
      idat.add(b.sublist(d, d + len));
    } else if (t == 'IEND') {
      break;
    }
    o = d + len + 4;
  }
  if (depth != 8 || interlace != 0 || (type != 2 && type != 6)) return null;
  final bpp = type == 6 ? 4 : 3;
  final raw = ZLibCodec().decode(idat.takeBytes());
  final stride = w * bpp;
  var prev = Uint8List(stride);
  for (var y = 0; y <= py; y++) {
    final start = y * (stride + 1);
    final filter = raw[start];
    final line = Uint8List.fromList(raw.sublist(start + 1, start + 1 + stride));
    for (var i = 0; i < stride; i++) {
      final a = i >= bpp ? line[i - bpp] : 0;
      final up = prev[i];
      final c = i >= bpp ? prev[i - bpp] : 0;
      final int v;
      switch (filter) {
        case 0:
          v = 0;
        case 1:
          v = a;
        case 2:
          v = up;
        case 3:
          v = (a + up) >> 1;
        case 4:
          final p = a + up - c;
          final pa = (p - a).abs(), pb = (p - up).abs(), pc = (p - c).abs();
          v = pa <= pb && pa <= pc ? a : (pb <= pc ? up : c);
        default:
          return null;
      }
      line[i] = (line[i] + v) & 0xFF;
    }
    prev = line;
  }
  return prev.sublist(px * bpp, px * bpp + 3);
}

// ── Hot restart with work in flight ──────────────────────────────────────────

/// Compresses clip.mp4 and upright.mp4 at once, three rounds, printing each
/// one's progress in quarters and the end of each round. A hot restart in
/// the middle of a round must not stop the app, and the next session's
/// rounds must end with two files.
Future<void> runCompressorStress() async {
  void say(String line) {
    // ignore: avoid_print
    print('[CompressorStress] $line');
  }

  try {
    final folder = await _fetch(_stressAddress, ['clip.mp4', 'upright.mp4']);
    say('session started');
    for (var round = 1; round <= 3; round++) {
      final told = <String, int>{};
      void Function(double) progress(String name) => (double p) {
            final quarter = (p * 4).floor();
            if (quarter > (told[name] ?? 0)) {
              told[name] = quarter;
              say('round $round $name ${quarter * 25}%');
            }
          };
      final results = await Future.wait([
        DartNativeCompressor.compressVideo(
          File('${folder.path}/clip.mp4'),
          quality: VideoQuality.p720,
          customBitRate: 3,
          onProgress: progress('clip'),
        ),
        DartNativeCompressor.compressVideo(
          File('${folder.path}/upright.mp4'),
          quality: VideoQuality.p720,
          customBitRate: 3,
          onProgress: progress('upright'),
        ),
      ]);
      say(
        'round $round ended: '
        '${results.map((r) => r == null ? 'null' : 'file').join(', ')}',
      );
      for (final r in results) {
        await r?.delete();
      }
    }
    say('DONE');
  } catch (e) {
    say('stopped: ${e.runtimeType}');
  }
}
