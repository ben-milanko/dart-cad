import 'dart:io';

/// Of the whole process, in bytes.
int? get memoryInUse => ProcessInfo.currentRss;

/// The most it has been since the app started.
int? get memoryAtMost => ProcessInfo.maxRss;

String? get systemVersion => Platform.operatingSystemVersion;
