import 'dart:async';
import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';

/// Files or a folder that the app wants, which the system would show a dialog
/// for.
class FileRequest {
  FileRequest._(
    this.save,
    this.folder, {
    this.many = false,
    this.types = const [],
    this.suggested,
  });

  late final int? window;

  /// To write to rather than to read.
  final bool save;
  final bool folder;
  final bool many;

  /// The extensions that will do, all when empty.
  final List<String> types;
  final String? suggested;
  final _chosen = Completer<List<String>>();

  Map<String, Object?> toJson() => {
    'for': folder
        ? 'a folder'
        : save
        ? 'the file to save as'
        : many
        ? 'files to open'
        : 'a file to open',
    if (types.isNotEmpty) 'types': types,
    'suggested_name': ?suggested,
  };

  /// What is wrong with [paths] for this.
  Future<String?> problem(List<String> paths) async {
    if (paths.length > 1 && !many) return 'Give one path.';
    for (final path in paths) {
      if (!File(path).isAbsolute) return '$path isn\'t a full path.';
      if (folder) {
        if (!await Directory(path).exists()) return 'There is no folder $path.';
        continue;
      }
      if (save) {
        final parent = File(path).parent.path;
        if (!await Directory(parent).exists()) {
          return 'There is no folder $parent.';
        }
        if (await Directory(path).exists()) return '$path is a folder.';
        continue;
      }
      if (!await File(path).exists()) return 'There is no file $path.';
      final dot = path.lastIndexOf('.');
      final type = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
      if (types.isNotEmpty && !types.contains(type)) {
        return '$path isn\'t one of ${types.join(', ')}.';
      }
    }
    return null;
  }
}

/// Stands in for the system's file dialogs. When an agent has the app ask for
/// a file, the agent gives its path, because it can't use those dialogs. For
/// the person they are as ever.
class AgentFiles extends FileSelectorPlatform {
  AgentFiles._(this._system, this._agentActs, this._window);

  static AgentFiles? _installed;

  /// The dialog that waits for an agent.
  static FileRequest? get wanted => _installed?._wanted;

  static void install(bool Function() agentActs, int? Function() window) {
    if (_installed != null) return;
    FileSelectorPlatform.instance = _installed = AgentFiles._(
      FileSelectorPlatform.instance,
      agentActs,
      window,
    );
  }

  static void remove() {
    final files = _installed;
    if (files == null) return;
    choose(const []);
    if (FileSelectorPlatform.instance == files) {
      FileSelectorPlatform.instance = files._system;
    }
    _installed = null;
  }

  /// Answers [wanted]. No paths is Cancel.
  static void choose(List<String> paths) {
    final request = _installed?._wanted;
    _installed?._wanted = null;
    request?._chosen.complete(paths);
  }

  final FileSelectorPlatform _system;
  final bool Function() _agentActs;
  final int? Function() _window;
  FileRequest? _wanted;

  Future<List<String>> _ask(FileRequest request) {
    choose(const []);
    request.window = _window();
    _wanted = request;
    return request._chosen.future;
  }

  static List<String> _types(List<XTypeGroup>? groups) {
    final all = [
      for (final g in groups ?? const <XTypeGroup>[]) ...?g.extensions,
    ];
    return {for (final e in all) e.toLowerCase()}.toList();
  }

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    if (!_agentActs()) {
      return _system.openFile(
        acceptedTypeGroups: acceptedTypeGroups,
        initialDirectory: initialDirectory,
        confirmButtonText: confirmButtonText,
      );
    }
    final paths = await _ask(
      FileRequest._(false, false, types: _types(acceptedTypeGroups)),
    );
    return paths.isEmpty ? null : XFile(paths.first);
  }

  @override
  Future<List<XFile>> openFiles({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    if (!_agentActs()) {
      return _system.openFiles(
        acceptedTypeGroups: acceptedTypeGroups,
        initialDirectory: initialDirectory,
        confirmButtonText: confirmButtonText,
      );
    }
    final paths = await _ask(
      FileRequest._(
        false,
        false,
        many: true,
        types: _types(acceptedTypeGroups),
      ),
    );
    return [for (final p in paths) XFile(p)];
  }

  @override
  Future<FileSaveLocation?> getSaveLocation({
    List<XTypeGroup>? acceptedTypeGroups,
    SaveDialogOptions options = const SaveDialogOptions(),
  }) async {
    if (!_agentActs()) {
      return _system.getSaveLocation(
        acceptedTypeGroups: acceptedTypeGroups,
        options: options,
      );
    }
    final paths = await _ask(
      FileRequest._(
        true,
        false,
        types: _types(acceptedTypeGroups),
        suggested: options.suggestedName,
      ),
    );
    return paths.isEmpty ? null : FileSaveLocation(paths.first);
  }

  @override
  Future<String?> getDirectoryPathWithOptions(FileDialogOptions options) async {
    if (!_agentActs()) return _system.getDirectoryPathWithOptions(options);
    return (await _ask(FileRequest._(false, true))).firstOrNull;
  }

  @override
  Future<String?> getDirectoryPath({
    String? initialDirectory,
    String? confirmButtonText,
  }) => getDirectoryPathWithOptions(
    FileDialogOptions(
      initialDirectory: initialDirectory,
      confirmButtonText: confirmButtonText,
    ),
  );
}
