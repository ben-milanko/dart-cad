import 'dart:async';

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'devtools.dart';

enum NoticeKind {
  /// Something the app did, such as a file it saved. Goes by itself.
  done,

  /// Something to know. Goes by itself.
  info,

  /// Something went wrong or was left out. Stays until it is dismissed.
  problem,
}

/// A line or two on what happened, shown by a [NoticeLayer].
class Notice {
  const Notice(this.text, {this.kind = NoticeKind.info, this.action});

  final String text;
  final NoticeKind kind;

  /// A button on it, which also dismisses it.
  final (String, VoidCallback)? action;
}

/// Shows a notice over the drawing. What a command found out or needs goes
/// to the command line instead, with `CadViewController.note`.
///
/// Never use Flutter's snack bars: they are as wide as the window and cover
/// the command line.
void notify(
  BuildContext context,
  String text, {
  NoticeKind kind = NoticeKind.info,
  (String, VoidCallback)? action,
}) {
  if (kind == NoticeKind.problem) DevTools.instance.add(text, isError: true);
  NoticeScope.maybeOf(context)?._add(Notice(text, kind: kind, action: action));
}

/// Holds the notices of a window, for the [NoticeLayer] of whichever page is
/// in front.
class NoticeScope extends StatefulWidget {
  const NoticeScope({super.key, required this.child});

  final Widget child;

  static NoticeScopeState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<NoticeScopeState>();

  @override
  State<NoticeScope> createState() => NoticeScopeState();
}

class NoticeScopeState extends State<NoticeScope> {
  static const _most = 4;

  final _notices = ValueNotifier<List<Notice>>(const []);
  final _timers = <Notice, Timer>{};

  /// What shows now, the newest last.
  List<Notice> get notices => _notices.value;

  void _add(Notice notice) {
    // Again rather than twice.
    for (final n in _notices.value) {
      if (n.text == notice.text) _remove(n);
    }
    final now = [..._notices.value, notice];
    while (now.length > _most) {
      final old = now.firstWhere(
        (n) => n.kind != NoticeKind.problem,
        orElse: () => now.first,
      );
      now.remove(old);
      _timers.remove(old)?.cancel();
    }
    _notices.value = now;
    _start(notice);
  }

  void _start(Notice notice) {
    if (notice.kind == NoticeKind.problem ||
        !_notices.value.contains(notice) ||
        // Someone who has the screen read out needs longer.
        MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    // Time to read it, and to reach its button.
    final seconds =
        4 + notice.text.length ~/ 30 + (notice.action == null ? 0 : 3);
    _timers[notice] = Timer(Duration(seconds: seconds), () => _remove(notice));
  }

  /// Keeps [notice] while the pointer is on it.
  void _hold(Notice notice) => _timers.remove(notice)?.cancel();

  void _remove(Notice notice) {
    _timers.remove(notice)?.cancel();
    _notices.value = [
      for (final n in _notices.value)
        if (n != notice) n,
    ];
  }

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _notices.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Where notices show: a stack in the bottom corner of what it fills, the
/// newest lowest. Everywhere else the pointer goes through it. Every page
/// with a drawing or a part has one on top of that.
class NoticeLayer extends StatelessWidget {
  const NoticeLayer({
    super.key,
    this.problem,
    this.onDismiss,
    this.action,
    this.lift = 0,
  });

  /// What is wrong with what is on screen, for as long as it is.
  final String? problem;

  /// Takes [problem] away.
  final VoidCallback? onDismiss;

  /// A button on [problem].
  final (String, VoidCallback)? action;

  /// Room to leave below for something else.
  final double lift;

  /// For a page on its own, as in a test.
  static final _none = ValueNotifier(const <Notice>[]);

  @override
  Widget build(BuildContext context) {
    final scope = NoticeScope.maybeOf(context);
    final dense = CadDensity.of(context).dense;
    return Padding(
      padding: const EdgeInsets.all(8) + EdgeInsets.only(bottom: lift),
      child: Align(
        alignment: dense
            ? AlignmentDirectional.bottomEnd
            : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: dense ? 360 : 560),
          child: ValueListenableBuilder(
            valueListenable: scope?._notices ?? _none,
            builder: (context, notices, _) => SingleChildScrollView(
              reverse: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: dense
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  if (problem case final text?)
                    _NoticeCard(
                      Notice(text, kind: NoticeKind.problem, action: action),
                      key: ValueKey(text),
                      onDismiss: onDismiss,
                    ),
                  for (final n in notices)
                    MouseRegion(
                      key: ObjectKey(n),
                      onEnter: (_) => scope!._hold(n),
                      onExit: (_) => scope!._start(n),
                      child: _NoticeCard(n, onDismiss: () => scope!._remove(n)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard(this.notice, {super.key, required this.onDismiss});

  final Notice notice;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    final problem = notice.kind == NoticeKind.problem;
    final (icon, color) = switch (notice.kind) {
      NoticeKind.done => (Icons.check, scheme.primary),
      NoticeKind.info => (Icons.info_outline, scheme.onSurfaceVariant),
      NoticeKind.problem => (Icons.error_outline, scheme.error),
    };
    final style = sizes.dense
        ? theme.textTheme.bodySmall!
        : theme.textTheme.bodyMedium!;
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 150),
      builder: (context, shown, child) => Opacity(opacity: shown, child: child),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Material(
          elevation: 3,
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(sizes.radius),
            side: BorderSide(
              color: problem ? scheme.error : scheme.outlineVariant,
            ),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: sizes.padding,
              end: 2,
              top: 2,
              bottom: 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: sizes.icon, color: color),
                const SizedBox(width: 8),
                Flexible(
                  fit: sizes.dense ? FlexFit.loose : FlexFit.tight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      notice.text,
                      style: style.copyWith(color: scheme.onSurface),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (notice.action case (final label, final run))
                  TextButton(
                    onPressed: () {
                      onDismiss?.call();
                      run();
                    },
                    child: Text(label),
                  ),
                if (onDismiss != null)
                  IconButton(
                    tooltip: appL10n(context).dismiss,
                    icon: const Icon(Icons.close),
                    onPressed: onDismiss,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
