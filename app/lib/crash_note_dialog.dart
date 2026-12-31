import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'crash_note.dart';
import 'crash_note_stub.dart'
    if (dart.library.io) 'crash_note_io.dart'
    if (dart.library.js_interop) 'crash_note_web.dart';
import 'l10n/app_l10n.dart';
import 'src/agent/person_only.dart';
import 'src/notices.dart';

/// Capture starts after DevTools, before the session is read. Only the first
/// window gets this object, even if it closes before the note arrives.
class CrashPrompt {
  CrashPrompt(this.notes) : pending = notes.start();

  factory CrashPrompt.start() =>
      CrashPrompt(CrashNotes(crashSource, postCrashNote));

  final CrashNotes notes;
  final Future<CrashNote?> pending;
  bool _claimed = false;

  Future<void> showWhenReady(
    BuildContext context, {
    required bool Function() busy,
    required bool Function() open,
  }) async {
    if (_claimed) return;
    _claimed = true;
    final note = await pending;
    if (note == null) return;
    while (true) {
      if (!context.mounted || !open()) return;
      if (!busy() &&
          ModalRoute.of(context)?.isCurrent == true &&
          PersonOnly.question == null) {
        if (!notes.beginPrompt(DateTime.now())) return;
        final strings = appL10n(context);
        final answer = await showCrashNote(context, note, notes.answer);
        if (!context.mounted || !open()) return;
        if (answer == CrashAnswer.sent) {
          notify(context, strings.crashSent, kind: NoticeKind.done);
        }
        if (answer == CrashAnswer.rejected) {
          notify(context, strings.crashFailure, kind: NoticeKind.problem);
        }
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }
}

Future<CrashAnswer?> showCrashNote(
  BuildContext context,
  CrashNote note,
  Future<CrashAnswer?> Function(bool) answer,
) {
  var busy = false;
  var failed = false;
  return PersonOnly.ask(
    appL10n(context).crashQuestion,
    () => showDialog<CrashAnswer>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final strings = appL10n(context);
          final sizes = CadDensity.of(context);
          final title = note.isWeb ? strings.crashWebTitle : strings.crashTitle;
          Future<void> respond(bool send) async {
            if (busy) return;
            setState(() => busy = true);
            final result = await answer(send);
            if (!context.mounted) return;
            if (result != null) {
              Navigator.of(context).pop(result);
            } else {
              setState(() {
                busy = false;
                failed = true;
              });
            }
          }

          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () {
                if (!busy) Navigator.of(context).pop();
              },
            },
            child: Focus(
              autofocus: true,
              child: CadAlertDialog(
                title: sizes.dense ? Text(title) : null,
                content: SizedBox(
                  width: sizes.text * 38,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // On a phone the heading alone can fill the screen
                        // at large text sizes. Scroll it with the question.
                        if (!sizes.dense) ...[
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          SizedBox(height: sizes.padding),
                        ],
                        Text(strings.crashQuestion),
                        SizedBox(height: sizes.padding),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Container(
                            constraints: BoxConstraints(
                              maxHeight: sizes.row * 7,
                            ),
                            width: double.infinity,
                            padding: EdgeInsets.all(sizes.padding),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(sizes.radius),
                            ),
                            child: SingleChildScrollView(
                              primary: false,
                              child: SelectableText(
                                note.text,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: sizes.smallText,
                                ),
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          // Line the label up with the text above it.
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          onPressed: () => launchUrl(
                            Uri.parse('https://dart-cad.com/privacy'),
                          ),
                          child: Text(strings.privacyPolicy),
                        ),
                        if (failed)
                          Text(
                            strings.crashFailure,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: busy ? null : () => respond(false),
                    child: Text(strings.crashDecline),
                  ),
                  FilledButton(
                    onPressed: busy ? null : () => respond(true),
                    child: Text(strings.crashSend),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
