/// Asks iOS to drop this device's copy of a file in the container, so that
/// the check's next download brings the file from iCloud.
///
/// The plugin has no call for this, and an app needs none: iOS drops copies
/// on its own when the device runs short of space. The check needs it to
/// stand in for a second device, or for a phone that was just restored.
library;

import 'dart:ffi';

import 'package:ffi/ffi.dart';

typedef _Id = Pointer<Void>;

final DynamicLibrary _process = DynamicLibrary.process();

final _class = _process.lookupFunction<
  _Id Function(Pointer<Utf8>),
  _Id Function(Pointer<Utf8>)
>('objc_getClass');

final _selector = _process.lookupFunction<
  _Id Function(Pointer<Utf8>),
  _Id Function(Pointer<Utf8>)
>('sel_registerName');

final _send = _process.lookupFunction<
  _Id Function(_Id, _Id),
  _Id Function(_Id, _Id)
>('objc_msgSend');

final _sendObject = _process.lookupFunction<
  _Id Function(_Id, _Id, _Id),
  _Id Function(_Id, _Id, _Id)
>('objc_msgSend');

final _sendText = _process.lookupFunction<
  _Id Function(_Id, _Id, Pointer<Utf8>),
  _Id Function(_Id, _Id, Pointer<Utf8>)
>('objc_msgSend');

final _sendEvict = _process.lookupFunction<
  Bool Function(_Id, _Id, _Id, Pointer<_Id>),
  bool Function(_Id, _Id, _Id, Pointer<_Id>)
>('objc_msgSend');

_Id _sel(String name) {
  final text = name.toNativeUtf8();
  try {
    return _selector(text);
  } finally {
    malloc.free(text);
  }
}

_Id _string(String value) {
  final type = 'NSString'.toNativeUtf8();
  final text = value.toNativeUtf8();
  try {
    return _sendText(_class(type), _sel('stringWithUTF8String:'), text);
  } finally {
    malloc.free(type);
    malloc.free(text);
  }
}

/// Drops the device's copy of [relativePath] in the container [containerId].
/// The file stays in iCloud and in every listing. Throws a [StateError] with
/// the system's words when iOS refuses, as it does for a file that is not
/// uploaded yet.
void evictFromDevice(String containerId, String relativePath) {
  final type = 'NSFileManager'.toNativeUtf8();
  final error = malloc<_Id>()..value = nullptr;
  try {
    final files = _send(_class(type), _sel('defaultManager'));
    final container = _sendObject(
      files,
      _sel('URLForUbiquityContainerIdentifier:'),
      _string(containerId),
    );
    if (container == nullptr) throw StateError('no container');
    final file = _sendObject(
      container,
      _sel('URLByAppendingPathComponent:'),
      _string(relativePath),
    );
    final dropped = _sendEvict(
      files,
      _sel('evictUbiquitousItemAtURL:error:'),
      file,
      error,
    );
    if (dropped) return;
    var words = 'iOS did not say why';
    if (error.value != nullptr) {
      final description = _send(error.value, _sel('localizedDescription'));
      final bytes = _send(description, _sel('UTF8String'));
      if (bytes != nullptr) words = bytes.cast<Utf8>().toDartString();
    }
    throw StateError('the copy on the device was not dropped: $words');
  } finally {
    malloc.free(type);
    malloc.free(error);
  }
}
