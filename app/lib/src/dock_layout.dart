import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'preferences.dart';

/// The sides a panel can be docked to. [start] is the left one where text
/// runs from left to right.
enum DockSide {
  start,
  end,
  top,
  bottom;

  /// Whether its panels lie above one another.
  bool get vertical => this == start || this == end;
}

/// Panels stacked as tabs in one place.
class DockGroup {
  DockGroup(this.panels, {this.active, this.share, this.rect});

  /// The ids of its panels, closed ones included: they come back here.
  final List<String> panels;

  /// The panel in front.
  String? active;

  /// Its length along the side it is docked to, beside those of the others
  /// there. Null for an equal part.
  double? share;

  /// Where it floats, or null when docked.
  Rect? rect;

  /// A floating group of which only the title shows.
  bool rolledUp = false;
}

/// The panels along one side.
class DockStrip {
  DockStrip([List<DockGroup>? groups]) : groups = groups ?? [];

  final List<DockGroup> groups;

  /// Its width, or height at the top and bottom, once it has been set.
  double? size;

  /// Only the names of its panels show.
  bool collapsed = false;
}

/// Where a dragged panel goes when it is let go.
sealed class DockTarget {
  const DockTarget();
}

/// Becomes a tab of [group], before the tab at [index] (at the end if null).
class DockAsTab extends DockTarget {
  const DockAsTab(this.group, [this.index]);
  final DockGroup group;
  final int? index;
}

/// Gets a place of its own before or after [group].
class DockBeside extends DockTarget {
  const DockBeside(this.group, {required this.after});
  final DockGroup group;
  final bool after;
}

/// Gets a place of its own at the end of [side].
class DockAtSide extends DockTarget {
  const DockAtSide(this.side);
  final DockSide side;
}

/// Floats at [rect].
class DockFloat extends DockTarget {
  const DockFloat(this.rect);
  final Rect rect;
}

/// Which panels are where. One belongs to each window; it is saved as it
/// changes, and a new window starts with the one changed last.
class DockLayout extends ChangeNotifier {
  /// [defaults] lists for each side its groups, each a list of panel ids.
  /// Without [preferences] nothing is saved. [json] is a layout from
  /// [toJson] to start with instead of the saved one, and [onSave] gets each
  /// that is saved.
  DockLayout({
    required this.defaults,
    this.closedAtFirst = const {},
    this.preferences,
    this.key = 'dock',
    Object? json,
    this.onSave,
  }) {
    _restore(json ?? preferences?.getJson(key));
  }

  final Map<DockSide, List<List<String>>> defaults;

  /// Those of [defaults] that are closed until they are asked for.
  final Set<String> closedAtFirst;
  final Preferences? preferences;

  final void Function(Map<String, Object?> json)? onSave;

  /// Where in [preferences] it is saved.
  final String key;

  late Map<DockSide, DockStrip> _strips;
  late List<DockGroup> _floating;
  late Set<String> _closed;

  DockStrip strip(DockSide side) => _strips[side]!;

  /// The floating groups, the front one last.
  List<DockGroup> get floating => List.unmodifiable(_floating);

  Iterable<DockGroup> get _groups =>
      _strips.values.expand((s) => s.groups).followedBy(_floating);

  /// Puts every panel back where it was at first.
  void reset() {
    _toDefaults();
    changed();
  }

  void _toDefaults() {
    _strips = {
      for (final side in DockSide.values)
        side: DockStrip([
          for (final g in defaults[side] ?? const <List<String>>[])
            DockGroup([...g]),
        ]),
    };
    _floating = [];
    _closed = {...closedAtFirst};
  }

  /// Saves and shows what was changed in the groups and strips.
  void changed() {
    _saveQuietly();
    notifyListeners();
  }

  /// Shows a change that is still going on, such as a drag.
  void changing() => notifyListeners();

  void _saveQuietly() {
    final json = toJson();
    preferences?.setJson(key, json);
    onSave?.call(json);
  }

  // Finding panels.

  DockGroup? groupOf(String id) {
    for (final g in _groups) {
      if (g.panels.contains(id)) return g;
    }
    return null;
  }

  /// The side [group] is docked to, or null when it floats.
  DockSide? sideOf(DockGroup group) {
    for (final e in _strips.entries) {
      if (e.value.groups.contains(group)) return e.key;
    }
    return null;
  }

  bool isOpen(String id) => !_closed.contains(id) && groupOf(id) != null;

  /// The panels of [group] that are open, of [available] ones.
  List<String> open(DockGroup group, Set<String> available) => [
    for (final p in group.panels)
      if (available.contains(p) && !_closed.contains(p)) p,
  ];

  /// The one in front of those.
  String? front(DockGroup group, Set<String> available) {
    final open = this.open(group, available);
    return open.contains(group.active) ? group.active : open.firstOrNull;
  }

  /// Whether the content of [id] can be seen.
  bool isShown(String id, Set<String> available) {
    final g = groupOf(id);
    if (g == null || front(g, available) != id) return false;
    final side = sideOf(g);
    return side == null ? !g.rolledUp : !strip(side).collapsed;
  }

  // Changing.

  /// Opens [id] and brings it to the front.
  void show(String id) {
    final g = groupOf(id);
    if (g == null) return;
    _closed.remove(id);
    g
      ..active = id
      ..rolledUp = false;
    final side = sideOf(g);
    if (side != null) {
      strip(side).collapsed = false;
    } else {
      _raise(g);
    }
    changed();
  }

  void close(String id) {
    if (_closed.add(id)) changed();
  }

  void setCollapsed(DockSide side, bool collapsed) {
    strip(side).collapsed = collapsed;
    changed();
  }

  void _raise(DockGroup g) {
    if (_floating.remove(g)) _floating.add(g);
  }

  /// Brings a floating group in front of the others.
  void raise(DockGroup g) {
    if (_floating.lastOrNull == g) return;
    _raise(g);
    changed();
  }

  /// Moves [panels] to [target], in their order.
  void move(List<String> panels, DockTarget target) {
    if (panels.isEmpty) return;
    final active = panels.contains(groupOf(panels.first)?.active)
        ? groupOf(panels.first)!.active!
        : panels.first;

    var index = 0;
    if (target is DockAsTab) {
      final to = target.group.panels;
      index = target.index ?? to.length;
      // Those before it that leave make way.
      index -= to.take(index).where(panels.contains).length;
    }
    final from = <DockGroup>{};
    for (final g in _groups.toList()) {
      if (g.panels.any(panels.contains)) from.add(g);
      g.panels.removeWhere(panels.contains);
    }
    final fresh = DockGroup([...panels], active: active);
    switch (target) {
      case DockAsTab(:final group):
        group.panels.insertAll(index, panels);
        group
          ..active = active
          ..rolledUp = false;
      case DockBeside(:final group, :final after):
        final groups = strip(sideOf(group)!).groups;
        // They share what the one had.
        if (group.share case final share?) {
          fresh.share = group.share = share / 2;
        }
        groups.insert(groups.indexOf(group) + (after ? 1 : 0), fresh);
      case DockAtSide(:final side):
        final s = strip(side)..collapsed = false;
        for (final g in s.groups) {
          g.share = null;
        }
        s.groups.add(fresh);
      case DockFloat(:final rect):
        _floating.add(fresh..rect = rect);
    }
    bool emptied(DockGroup g) => g.panels.isEmpty && from.contains(g);
    for (final s in _strips.values) {
      s.groups.removeWhere(emptied);
    }
    _floating.removeWhere(emptied);
    changed();
  }

  // Saving.

  Map<String, Object?> toJson() {
    Map<String, Object?> group(DockGroup g) => {
      'panels': g.panels,
      'active': ?g.active,
      'share': ?g.share,
      if (g.rect case final r?) 'rect': [r.left, r.top, r.width, r.height],
      if (g.rolledUp) 'rolledUp': true,
    };
    return {
      for (final MapEntry(key: side, value: s) in _strips.entries)
        side.name: {
          'size': ?s.size,
          if (s.collapsed) 'collapsed': true,
          'groups': [for (final g in s.groups) group(g)],
        },
      'floating': [for (final g in _floating) group(g)],
      'closed': _closed.toList(),
    };
  }

  /// Reads a saved layout, leaving out what can't be read. Panels that it
  /// doesn't have, as they are newer, go where they are at first.
  void _restore(Object? json) {
    _toDefaults();
    if (json is! Map) return;
    final seen = <String>{};
    double? number(Object? v) =>
        v is num && v.isFinite && v > 0 ? v.toDouble() : null;
    Rect? rect(Object? v) {
      if (v is! List || v.length != 4) return null;
      final n = v.whereType<num>().where((n) => n.isFinite).toList();
      if (n.length != 4 || n[2] <= 0 || n[3] <= 0) return null;
      return Rect.fromLTWH(
        n[0].toDouble(),
        n[1].toDouble(),
        n[2].toDouble(),
        n[3].toDouble(),
      );
    }

    List<DockGroup> groups(Object? v, {bool floating = false}) {
      final out = <DockGroup>[];
      for (final g in v is List ? v : const <Object?>[]) {
        if (g is! Map) continue;
        final panels = g['panels'], active = g['active'];
        final at = floating ? rect(g['rect']) : null;
        if (panels is! List || floating && at == null) continue;
        final ids = panels.whereType<String>().where(seen.add).toList();
        if (ids.isEmpty) continue;
        out.add(
          DockGroup(
            ids,
            active: active is String ? active : null,
            share: number(g['share']),
            rect: at,
          )..rolledUp = floating && g['rolledUp'] == true,
        );
      }
      return out;
    }

    _strips = {
      for (final side in DockSide.values)
        side: switch (json[side.name]) {
          final Map<Object?, Object?> s =>
            DockStrip(groups(s['groups']))
              ..size = number(s['size'])
              ..collapsed = s['collapsed'] == true,
          _ => DockStrip(),
        },
    };
    _floating = groups(json['floating'], floating: true);
    final closed = json['closed'];
    _closed = {
      if (closed is List) ...closed.whereType<String>(),
      ...closedAtFirst.difference(seen),
    };

    for (final MapEntry(key: side, value: groups) in defaults.entries) {
      for (final ids in groups) {
        final missing = ids.where((id) => !seen.contains(id)).toList();
        if (missing.isEmpty) continue;
        final mates = ids.map(groupOf).nonNulls.firstOrNull;
        if (mates != null) {
          mates.panels.addAll(missing);
        } else {
          strip(side).groups.add(DockGroup(missing));
        }
        seen.addAll(missing);
      }
    }
  }
}

/// Sizes that depend on the density of the interface.
class DockSizes {
  const DockSizes({
    required this.side,
    required this.bar,
    required this.rail,
    required this.minWidth,
    required this.minHeight,
    this.gap = 1,
  });

  /// Width at the sides, until it is changed.
  final double side;

  /// Height at the top and bottom, until it is changed.
  final double bar;

  /// Thickness of a collapsed side.
  final double rail;

  /// The least a panel can be made.
  final double minWidth, minHeight;

  /// The line between panels.
  final double gap;
}

/// A line that can be dragged: the inner edge of [side], or the one between
/// two groups there.
class DockSplitter {
  const DockSplitter(this.side, this.line, {this.before, this.after});
  final DockSide side;
  final Rect line;
  final DockGroup? before, after;

  /// Whether dragging it changes the width of what is beside it.
  bool get movesSideways => (before == null) == side.vertical;
}

/// Where everything lies in an area of some size. Distances run from the
/// start edge.
class DockGeometry {
  DockGeometry(DockLayout layout, Set<String> available, Size area, this.sizes)
    : bounds = Offset.zero & area {
    final shown = {
      for (final side in DockSide.values)
        side: [
          for (final g in layout.strip(side).groups)
            if (layout.open(g, available).isNotEmpty) g,
        ],
    };
    double wanted(DockSide side) {
      if (shown[side]!.isEmpty) return 0;
      final s = layout.strip(side);
      if (s.collapsed) return sizes.rail;
      return side.vertical
          ? math.max(s.size ?? sizes.side, sizes.minWidth)
          : math.max(s.size ?? sizes.bar, sizes.minHeight);
    }

    // The middle keeps some room: both sides give way to it alike.
    (double, double) fit(DockSide a, DockSide b, double room) {
      final x = wanted(a), y = wanted(b);
      final most = math.max(0.0, room * 0.8);
      final f = x + y > most ? most / (x + y) : 1.0;
      return ((x * f).roundToDouble(), (y * f).roundToDouble());
    }

    final (start, end) = fit(DockSide.start, DockSide.end, area.width);
    final (top, bottom) = fit(DockSide.top, DockSide.bottom, area.height);
    final gap = sizes.gap;
    double line(DockSide side) => shown[side]!.isEmpty ? 0 : gap;
    center = Rect.fromLTRB(
      start + line(DockSide.start),
      top + line(DockSide.top),
      area.width - end - line(DockSide.end),
      area.height - bottom - line(DockSide.bottom),
    );
    final rects = {
      DockSide.start: Rect.fromLTWH(0, 0, start, area.height),
      DockSide.end: Rect.fromLTWH(area.width - end, 0, end, area.height),
      DockSide.top: Rect.fromLTWH(center.left, 0, center.width, top),
      DockSide.bottom: Rect.fromLTWH(
        center.left,
        area.height - bottom,
        center.width,
        bottom,
      ),
    };
    for (final MapEntry(key: side, value: r) in rects.entries) {
      final list = shown[side]!;
      if (list.isEmpty) continue;
      strips[side] = r;
      final edge = switch (side) {
        DockSide.start => Rect.fromLTWH(r.right, r.top, gap, r.height),
        DockSide.end => Rect.fromLTWH(r.left - gap, r.top, gap, r.height),
        DockSide.top => Rect.fromLTWH(r.left, r.bottom, r.width, gap),
        DockSide.bottom => Rect.fromLTWH(r.left, r.top - gap, r.width, gap),
      };
      lines.add(edge);
      if (layout.strip(side).collapsed) {
        rails[side] = list;
        continue;
      }
      splitters.add(DockSplitter(side, edge));
      _divide(side, r, list);
    }
    for (final g in layout.floating) {
      if (layout.open(g, available).isEmpty) continue;
      floats[g] = clampFloat(g.rect!, area);
    }
  }

  void _divide(DockSide side, Rect r, List<DockGroup> list) {
    final gap = sizes.gap;
    final room = (side.vertical ? r.height : r.width) - gap * (list.length - 1);
    final least = math.min(
      side.vertical ? sizes.minHeight : sizes.minWidth,
      room / list.length,
    );
    // New ones get the average of those that have a share.
    final known = list.map((g) => g.share).nonNulls;
    final mean = known.isEmpty
        ? 1.0
        : known.fold(0.0, (a, b) => a + b) / known.length;
    final shares = [for (final g in list) g.share ?? mean];
    final sum = shares.fold(0.0, (a, b) => a + b);
    final spare = room - least * list.length;
    // What is asked for beyond the least, scaled to what there is.
    final extra = [
      for (final s in shares) math.max(0.0, s / sum * room - least),
    ];
    final extras = extra.fold(0.0, (a, b) => a + b);
    var at = side.vertical ? r.top : r.left;
    for (final (i, g) in list.indexed) {
      final length =
          least +
          (extras > 0 ? extra[i] / extras * spare : spare / list.length);
      groups[g] = side.vertical
          ? Rect.fromLTWH(r.left, at, r.width, length)
          : Rect.fromLTWH(at, r.top, length, r.height);
      at += length;
      if (i == list.length - 1) break;
      final line = side.vertical
          ? Rect.fromLTWH(r.left, at, r.width, gap)
          : Rect.fromLTWH(at, r.top, gap, r.height);
      lines.add(line);
      splitters.add(DockSplitter(side, line, before: g, after: list[i + 1]));
      at += gap;
    }
  }

  final DockSizes sizes;
  final Rect bounds;

  /// What is left for the drawing.
  late final Rect center;

  /// Sides with panels.
  final strips = <DockSide, Rect>{};

  /// Collapsed sides, and the groups there.
  final rails = <DockSide, List<DockGroup>>{};

  final groups = <DockGroup, Rect>{};
  final floats = <DockGroup, Rect>{};
  final splitters = <DockSplitter>[];
  final lines = <Rect>[];

  /// [r] moved and made smaller so that its title stays within reach.
  static Rect clampFloat(Rect r, Size area) {
    final w = math.min(r.width, math.max(area.width, 80.0));
    final h = math.min(r.height, math.max(area.height, 40.0));
    const reach = 60.0;
    return Rect.fromLTWH(
      r.left.clamp(reach - w, math.max(reach - w, area.width - reach)),
      r.top.clamp(0, math.max(0.0, area.height - 24)),
      w,
      h,
    );
  }

  /// Drags [s] by [delta] from where it is, changing [layout].
  void drag(DockLayout layout, DockSplitter s, Offset delta) {
    final by = s.movesSideways ? delta.dx : delta.dy;
    if ((s.before, s.after) case (final a?, final b?)) {
      double length(DockGroup g) =>
          s.side.vertical ? groups[g]!.height : groups[g]!.width;
      final least = s.side.vertical ? sizes.minHeight : sizes.minWidth;
      final sum = length(a) + length(b);
      if (sum < least * 2) return;
      // All of them, so that the shares are in one unit.
      for (final g in layout.strip(s.side).groups) {
        g.share = groups.containsKey(g) ? length(g) : null;
      }
      a.share = (length(a) + by).clamp(least, sum - least);
      b.share = sum - a.share!;
      return;
    }
    final now = strips[s.side]!;
    final size = switch (s.side) {
      DockSide.start => now.width + by,
      DockSide.end => now.width - by,
      DockSide.top => now.height + by,
      DockSide.bottom => now.height - by,
    };
    final least = s.side.vertical ? sizes.minWidth : sizes.minHeight;
    final room = s.side.vertical ? center.width : center.height;
    final most =
        (s.side.vertical ? now.width : now.height) + math.max(0, room - 80);
    layout.strip(s.side).size = size.clamp(least, math.max(least, most));
  }

  /// How near an edge a panel is docked there.
  static const edge = 32.0;

  /// Where panels dragged to [p] go, other than to a tab: null to float.
  /// [moving] is the group they leave empty, if any.
  DockTarget? target(Offset p, {DockGroup? moving}) {
    for (final g in floats.keys.toList().reversed) {
      if (g != moving && floats[g]!.contains(p)) return DockAsTab(g);
    }
    for (final MapEntry(key: g, value: r) in groups.entries) {
      if (!r.contains(p)) continue;
      if (g == moving) return null;
      final vertical = strips.entries
          .firstWhere((e) => e.value.contains(r.center))
          .key
          .vertical;
      final f = vertical
          ? (p.dy - r.top) / r.height
          : (p.dx - r.left) / r.width;
      if (f < 0.25) return DockBeside(g, after: false);
      if (f > 0.75) return DockBeside(g, after: true);
      return DockAsTab(g);
    }
    for (final MapEntry(key: side, value: r) in strips.entries) {
      if (rails.containsKey(side) && r.contains(p)) return DockAtSide(side);
    }
    // Past an edge, over the tools or the title bar, counts as at it.
    final near = {
      DockSide.start: p.dx - center.left,
      DockSide.end: center.right - p.dx,
      DockSide.top: p.dy - center.top,
      DockSide.bottom: center.bottom - p.dy,
    }..removeWhere((side, d) => strips.containsKey(side) || d > edge);
    if (near.isEmpty) return null;
    return DockAtSide(
      near.entries.reduce((a, b) => a.value <= b.value ? a : b).key,
    );
  }

  /// The place that [t] stands for, to show while dragging.
  Rect preview(DockTarget t) {
    switch (t) {
      case DockFloat(:final rect):
        return rect;
      case DockAsTab(:final group):
        return groups[group] ?? floats[group]!;
      case DockBeside(:final group, :final after):
        final r = groups[group]!;
        final side = strips.entries
            .firstWhere((e) => e.value.contains(r.center))
            .key;
        return side.vertical
            ? Rect.fromLTWH(
                r.left,
                after ? r.center.dy : r.top,
                r.width,
                r.height / 2,
              )
            : Rect.fromLTWH(
                after ? r.center.dx : r.left,
                r.top,
                r.width / 2,
                r.height,
              );
      case DockAtSide(:final side):
        final c = center;
        final w = math.min(sizes.side, c.width / 2);
        final h = math.min(sizes.bar, c.height / 2);
        return switch (side) {
          DockSide.start => Rect.fromLTWH(c.left, 0, w, bounds.height),
          DockSide.end => Rect.fromLTWH(c.right - w, 0, w, bounds.height),
          DockSide.top => Rect.fromLTWH(c.left, c.top, c.width, h),
          DockSide.bottom => Rect.fromLTWH(c.left, c.bottom - h, c.width, h),
        };
    }
  }
}
