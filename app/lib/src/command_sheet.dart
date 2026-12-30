import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'ribbon_layout.dart';
import 'tools.dart';

/// A phone uses the standard ribbon groups, including the commands in
/// split buttons. Return the choice before opening a drawer or another page.
Future<String?> showCommandSheet(
  BuildContext context,
  CadViewController c,
  Map<String, ToolAction> actions, {
  required Widget aids,
}) {
  final tabs = [
    for (final tab in ribbonTabs)
      if (switch (tab.context) {
        .always => true,
        .layout => c.layout != null,
        .block => c.editedBlock != null,
      })
        tab,
  ];
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: DefaultTabController(
          length: tabs.length,
          child: _Tools(tabs, actions, c.commandName, aids),
        ),
      ),
    ),
  );
}

class _Tools extends StatefulWidget {
  const _Tools(this.tabs, this.actions, this.running, this.aids);
  final List<RibbonTab> tabs;
  final Map<String, ToolAction> actions;
  final String? running;
  final Widget aids;

  @override
  State<_Tools> createState() => _ToolsState();
}

class _ToolsState extends State<_Tools> {
  final _search = TextEditingController();
  int _current = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final sizes = CadDensity.of(context);
    final query = _search.text.trim().toLowerCase();
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth - 2 * sizes.gap;
        final columns = (width / (2 * sizes.button)).floor().clamp(1, 7);
        final groups = _groups(query, width / columns);
        return SizedBox(
          height: box.maxHeight * 0.9,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      autocorrect: false,
                      decoration: InputDecoration(
                        hintText: l.ribbonFindTool,
                        prefixIcon: const Icon(Icons.search),
                        border: InputBorder.none,
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: cadL10n(context).clear,
                                icon: const Icon(Icons.clear),
                                onPressed: () => setState(_search.clear),
                              ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  CloseButton(onPressed: () => Navigator.pop(context)),
                ],
              ),
              if (query.isEmpty && box.maxHeight > 160)
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  onTap: (i) => setState(() => _current = i),
                  tabs: [for (final t in widget.tabs) Tab(text: t.labelIn(l))],
                ),
              if (query.isEmpty && box.maxHeight > 260)
                SizedBox(height: sizes.button, child: widget.aids),
              Expanded(
                child: groups.isEmpty
                    ? Center(child: Text(cadL10n(context).findNoMatches))
                    : ListView(
                        key: ValueKey((_current, query)),
                        padding: EdgeInsets.all(sizes.gap),
                        children: groups,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _groups(String query, double width) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final tabs = widget.tabs;
    final shown = <String>{'_resetPanels'}; // Only the desktop has docks.
    final groups = <Widget>[];
    for (final tab in query.isEmpty ? [tabs[_current]] : tabs) {
      for (final group in tab.groups) {
        final buttons = <Widget>[];
        for (final item in group.items) {
          for (final name in [item.command, ...item.more]) {
            if (!shown.add(name)) continue;
            final tool = tools[name]!;
            final label = tool.labelIn(context);
            if (query.isNotEmpty &&
                ![
                  label,
                  tool.typed ?? name,
                  tool.alias,
                ].any((s) => s.toLowerCase().contains(query))) {
              continue;
            }
            buttons.add(SizedBox(width: width, child: _button(tool, label)));
          }
        }
        if (buttons.isEmpty) continue;
        groups.addAll([
          Padding(
            padding: EdgeInsets.all(CadDensity.of(context).gap),
            child: Text(group.labelIn(l), style: theme.textTheme.titleSmall),
          ),
          Wrap(children: buttons),
        ]);
      }
    }
    return groups;
  }

  Widget _button(AppTool tool, String label) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final action = widget.actions[tool.command];
    final selected = action?.on ?? widget.running == tool.command;
    final enabled = action?.enabled ?? true;
    return Tooltip(
      message: tool.tooltipIn(context),
      child: Material(
        color: selected
            ? theme.colorScheme.secondaryContainer
            : Colors.transparent,
        borderRadius: BorderRadius.circular(sizes.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? () => Navigator.pop(context, tool.command) : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.38,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: sizes.gap, horizontal: 2),
              child: Column(
                children: [
                  tool.iconWidget(24),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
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
