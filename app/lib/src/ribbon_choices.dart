import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ribbon_layout.dart';
import 'tools.dart';

/// A place on the ribbon: a tab, a group of it, or a button of that.
typedef RibbonPlace = ({int tab, int? group, int? item});

/// What the user has made of the ribbon, saved between runs.
class RibbonChoices extends ChangeNotifier {
  RibbonChoices();

  static const _key = 'ribbonLayout';

  /// A saved layout is a few kilobytes; anything far beyond that is broken.
  static const _maxSaved = 1 << 20;

  List<RibbonTab> _tabs = ribbonTabs;
  List<RibbonTab> get tabs => _tabs;
  set tabs(List<RibbonTab> v) {
    _tabs = v;
    notifyListeners();
  }

  bool get isStandard => identical(_tabs, ribbonTabs);

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    try {
      final saved = await SharedPreferencesAsync().getString(_key);
      if (_disposed || saved == null || saved.length > _maxSaved) return;
      tabs = decode(jsonDecode(saved)) ?? ribbonTabs;
    } catch (_) {
      // The standard ribbon, then.
    }
  }

  Future<void> save() async {
    try {
      final prefs = SharedPreferencesAsync();
      if (isStandard) {
        await prefs.remove(_key);
      } else {
        await prefs.setString(_key, jsonEncode(encode(_tabs)));
      }
    } catch (_) {
      // Only for this time, then.
    }
  }

  // --- changes; places are of the tabs before each ---

  RibbonTab tabAt(RibbonPlace p) => _tabs[p.tab];
  RibbonGroup? groupAt(RibbonPlace p) =>
      p.group == null ? null : tabAt(p).groups[p.group!];
  RibbonItem? itemAt(RibbonPlace p) =>
      p.item == null ? null : groupAt(p)!.items[p.item!];

  void _setTab(int i, RibbonTab t) => tabs = [..._tabs]..[i] = t;

  void _setGroups(int tab, List<RibbonGroup> groups) =>
      _setTab(tab, _tabs[tab].copyWith(groups: groups));

  void _setItems(RibbonPlace p, List<RibbonItem> items) => _setGroups(
    p.tab,
    [...tabAt(p).groups]..[p.group!] = groupAt(p)!.copyWith(items: items),
  );

  /// Whether the tab at [i] can be hidden or removed: one has to stay.
  bool canHide(int i) =>
      _tabs[i].context != .always ||
      _tabs.indexed.any(
        (t) => t.$1 != i && t.$2.context == .always && !t.$2.hidden,
      );

  void setHidden(int tab, bool hidden) {
    if (hidden && !canHide(tab)) return;
    _setTab(tab, _tabs[tab].copyWith(hidden: hidden));
  }

  /// Takes away what is at [p]. A tab that isn't the user's own only hides.
  void remove(RibbonPlace p) {
    if (p.item case final i?) {
      _setItems(p, [...groupAt(p)!.items]..removeAt(i));
    } else if (p.group case final g?) {
      _setGroups(p.tab, [...tabAt(p).groups]..removeAt(g));
    } else if (!tabAt(p).custom) {
      setHidden(p.tab, true);
    } else if (canHide(p.tab)) {
      tabs = [..._tabs]..removeAt(p.tab);
    }
  }

  void setLarge(RibbonPlace p, bool large) => _setItems(
    p,
    [...groupAt(p)!.items]..[p.item!] = itemAt(p)!.copyWith(large: large),
  );

  void rename(RibbonPlace p, String name) => p.group == null
      ? _setTab(p.tab, tabAt(p).copyWith(name: name))
      : _setGroups(
          p.tab,
          [...tabAt(p).groups]..[p.group!] = groupAt(p)!.copyWith(name: name),
        );

  /// An id no tab or group has.
  String _newId() {
    final used = {
      for (final t in _tabs) ...[t.id, for (final g in t.groups) g.id],
    };
    for (var i = 1; ; i++) {
      if (!used.contains('own.$i')) return 'own.$i';
    }
  }

  RibbonPlace addTab(String name, {required int after}) {
    tabs = [..._tabs]
      ..insert(after + 1, RibbonTab(_newId(), null, const [], name: name));
    return (tab: after + 1, group: null, item: null);
  }

  RibbonPlace addGroup(String name, RibbonPlace near) {
    final at = near.group == null ? tabAt(near).groups.length : near.group! + 1;
    _setGroups(
      near.tab,
      [...tabAt(near).groups]
        ..insert(at, RibbonGroup(_newId(), null, const [], name: name)),
    );
    return (tab: near.tab, group: at, item: null);
  }

  /// Puts the tool called [command] at [p]: after a button, or at the end of
  /// a group or of a tab's last one. Null when that tab has no group.
  RibbonPlace? addTool(String command, RibbonPlace p) {
    final g = p.group ?? tabAt(p).groups.length - 1;
    if (g < 0) return null;
    final group = tabAt(p).groups[g];
    // Once in a group is enough.
    final there = group.items.indexWhere((i) => i.command == command);
    if (there >= 0) return (tab: p.tab, group: g, item: there);
    final at = p.item == null ? group.items.length : p.item! + 1;
    final to = (tab: p.tab, group: g, item: at);
    _setItems(to, [...group.items]..insert(at, RibbonItem(command)));
    return to;
  }

  /// Where [p] goes one step up or down, past the end of its group or tab
  /// into the next; null at the very end.
  RibbonPlace? _step(RibbonPlace p, int by) {
    if (p.item case final i?) {
      final to = i + by;
      if (to >= 0 && to < groupAt(p)!.items.length) {
        return (tab: p.tab, group: p.group, item: to);
      }
      final g = p.group! + by;
      if (g < 0 || g >= tabAt(p).groups.length) return null;
      return (
        tab: p.tab,
        group: g,
        item: by > 0 ? 0 : tabAt(p).groups[g].items.length,
      );
    }
    if (p.group case final g?) {
      final to = g + by;
      if (to >= 0 && to < tabAt(p).groups.length) {
        return (tab: p.tab, group: to, item: null);
      }
      final t = p.tab + by;
      if (t < 0 || t >= _tabs.length) return null;
      return (tab: t, group: by > 0 ? 0 : _tabs[t].groups.length, item: null);
    }
    final to = p.tab + by;
    return to < 0 || to >= _tabs.length
        ? null
        : (tab: to, group: null, item: null);
  }

  bool canStep(RibbonPlace p, int by) => _step(p, by) != null;

  /// Moves what is at [p] one step up (-1) or down (1), and gives where it is.
  RibbonPlace step(RibbonPlace p, int by) {
    final to = _step(p, by);
    if (to == null) return p;
    _put(p, to);
    return to;
  }

  /// Takes out what is at [from] and puts it in at [to], a place counted
  /// without it.
  void _put(RibbonPlace from, RibbonPlace to) {
    final out = [
      for (final t in _tabs)
        t.copyWith(
          groups: [
            for (final g in t.groups) g.copyWith(items: [...g.items]),
          ],
        ),
    ];
    if (from.item case final i?) {
      final it = out[from.tab].groups[from.group!].items.removeAt(i);
      out[to.tab].groups[to.group!].items.insert(to.item!, it);
    } else if (from.group case final g?) {
      final it = out[from.tab].groups.removeAt(g);
      out[to.tab].groups.insert(to.group!, it);
    } else {
      out.insert(to.tab, out.removeAt(from.tab));
    }
    tabs = out;
  }

  /// Whether what is at [from] can be dropped on [to].
  bool canDrop(RibbonPlace from, RibbonPlace to) {
    if (from == to) return false;
    if (from.item != null) return to.group != null;
    if (from.group != null) return to.item == null;
    return to.group == null;
  }

  /// Drops what is at [from] on [to]: before one of its own kind, or at the
  /// end of what holds such. Gives where it is then.
  RibbonPlace drop(RibbonPlace from, RibbonPlace to) {
    // Taking it out moves up what follows it.
    int less(int at, int from, bool same) => same && from < at ? at - 1 : at;
    final RibbonPlace at;
    if (from.item case final i?) {
      final same = from.tab == to.tab && from.group == to.group;
      final end = groupAt(to)!.items.length;
      at = (tab: to.tab, group: to.group, item: less(to.item ?? end, i, same));
    } else if (from.group case final g?) {
      final end = tabAt(to).groups.length;
      at = (
        tab: to.tab,
        group: less(to.group ?? end, g, from.tab == to.tab),
        item: null,
      );
    } else {
      at = (tab: less(to.tab, from.tab, true), group: null, item: null);
    }
    _put(from, at);
    return at;
  }

  // --- saving ---

  @visibleForTesting
  static Map<String, Object?> encode(List<RibbonTab> tabs) => {
    // A tool that isn't here is newer than what is saved.
    'known': [...tools.keys],
    'tabs': [
      for (final t in tabs)
        {
          'id': t.id,
          'name': ?t.name,
          if (t.hidden) 'hidden': true,
          'groups': [
            for (final g in t.groups)
              {
                'id': g.id,
                'name': ?g.name,
                'items': [
                  for (final i in g.items)
                    {
                      'tool': i.command,
                      if (i.large) 'large': true,
                      if (i.more.isNotEmpty) 'more': i.more,
                    },
                ],
              },
          ],
        },
    ],
  };

  /// The tabs [json] tells of, with the tools and tabs added since it was
  /// saved in their standard places; null when it makes no sense. Tools that
  /// are gone are left out.
  @visibleForTesting
  static List<RibbonTab>? decode(Object? json) {
    if (json case {
      'known': final List<Object?> known,
      'tabs': final List<Object?> saved,
    }) {
      final standardTabs = {for (final t in ribbonTabs) t.id: t};
      final standardGroups = {
        for (final t in ribbonTabs)
          for (final g in t.groups) g.id: g,
      };
      final seen = <String>{};
      final out = <RibbonTab>[];
      for (final t in saved) {
        if (t case {
          'id': final String id,
          'groups': final List<Object?> groups,
        }) {
          final standard = standardTabs[id];
          final name = _text(t['name']);
          if (standard == null && name == null || !seen.add(id)) continue;
          out.add(
            RibbonTab(
              id,
              standard?.label,
              [
                for (final g in groups)
                  if (g
                      case {
                        'id': final String id,
                        'items': final List<Object?> items,
                      }
                      when (standardGroups[id] != null ||
                              _text(g['name']) != null) &&
                          seen.add(id))
                    RibbonGroup(id, standardGroups[id]?.label, [
                      ...items.map(_item).nonNulls,
                    ], name: _text(g['name'])),
              ],
              context: standard?.context ?? .always,
              name: name,
              hidden: t['hidden'] == true,
            ),
          );
        }
      }
      _addNew(out, {...known});
      // One has to show.
      return out.any((t) => t.context == .always && !t.hidden) ? out : null;
    }
    return null;
  }

  static String? _text(Object? v) =>
      v is String && v.trim().isNotEmpty ? v : null;

  static RibbonItem? _item(Object? json) {
    if (json case {'tool': final String command}) {
      final more = json['more'];
      final all = [
        command,
        if (more is List) ...more.whereType<String>(),
      ].where(tools.containsKey).toList();
      if (all.isEmpty) return null;
      return RibbonItem(
        all.first,
        large: json['large'] == true,
        more: all.sublist(1),
      );
    }
    return null;
  }

  static void _addNew(List<RibbonTab> out, Set<Object?> known) {
    for (final (at, tab) in ribbonTabs.indexed) {
      var t = out.indexWhere((t) => t.id == tab.id);
      if (t < 0) {
        // Tabs are hidden, never removed, so this one is new.
        t = at.clamp(0, out.length);
        out.insert(t, tab);
        continue;
      }
      for (final group in tab.groups) {
        final fresh = [
          for (final i in group.items)
            if (!known.contains(i.command))
              i
            else
              for (final m in i.more)
                if (!known.contains(m)) RibbonItem(m),
        ];
        if (fresh.isEmpty) continue;
        final home = out.indexWhere(
          (t) => t.groups.any((g) => g.id == group.id),
        );
        if (home < 0) {
          out[t] = out[t].copyWith(
            groups: [
              ...out[t].groups,
              group.copyWith(items: fresh),
            ],
          );
        } else {
          out[home] = out[home].copyWith(
            groups: [
              for (final g in out[home].groups)
                g.id == group.id
                    ? g.copyWith(items: [...g.items, ...fresh])
                    : g,
            ],
          );
        }
      }
    }
  }
}
