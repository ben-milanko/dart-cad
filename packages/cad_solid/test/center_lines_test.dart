import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

SolidFeature _box(
  double x,
  double y,
  double z,
  List<List<CadPolylineVertex>> holes,
) => SolidFeature(
  kind: SolidKind.extrusion,
  sizes: {SolidSize.height: z},
  outline: rectangleLoop(0, 0, x, y),
  holes: holes,
);

ModelPiece _piece(PartSource s) => ModelPiece(s.mesh()!, rounds: s.rounds);

void main() {
  // A big hole, a small one, and a small one in line with it from the side.
  final plate = _piece(
    PartSource.solids([
      _box(100, 60, 10, [
        circleLoop(30, 30, 10),
        circleLoop(70, 20, 2),
        circleLoop(70, 45, 2),
      ]),
    ]),
  );

  List<CadLine> lines(
    List<ModelPiece> pieces,
    ViewDirection d, {
    bool hidden = true,
    SectionPath? path,
  }) => centerLines(
    pieces,
    d.frame,
    projectPieces(pieces, d.frame, path: path),
    hidden: hidden,
    mm: 1,
  ).cast();

  double length(CadLine l) => (l.end - l.start).length;

  test('crosses, in pieces when there is room', () {
    final all = lines([plate], ViewDirection.top);
    expect(all, hasLength(6 + 2 + 2));
    expect(all.every((l) => l.props.layer == centerLayer), isTrue);
    final small = [
      for (final l in all)
        if (l.start.x > 60) l,
    ];
    expect(small.map(length), everyElement(closeTo(8, 1e-6)));
    var reach = 0.0;
    for (final l in all) {
      if (l.start.x < 60 && l.end.x > reach) reach = l.end.x;
    }
    expect(reach, closeTo(30 + 10 + 2, 1e-6));
  });

  test('a cross where only a part of the hole is seen', () {
    final lid = _piece(PartSource.solids([_box(30, 60, 5, const [])])).moved(
      const Frame3(
        CadVec3(0, 0, 10),
        CadVec3(1, 0),
        CadVec3(0, 1),
        CadVec3.unitZ,
      ),
    );
    final seen = lines([plate, lid], ViewDirection.top, hidden: false);
    expect(seen, hasLength(10));
  });

  test('axes from the side, for what is drawn', () {
    final front = lines([plate], ViewDirection.front);
    // The two small holes are behind each other.
    expect(front, hasLength(2));
    expect(front.map(length), everyElement(closeTo(14, 1e-6)));
    expect(front.first.props.linetype.name, 'CENTER');
    expect(lines([plate], ViewDirection.front, hidden: false), isEmpty);
    // Cut through the big hole, that one shows.
    final cut = lines(
      [plate],
      ViewDirection.front,
      hidden: false,
      path: SectionPath.through(const [
        CadVec3(-5, 30),
        CadVec3(105, 30),
      ], ViewDirection.front.frame.z),
    );
    expect(cut.single.start.x, closeTo(30, 1e-6));
    expect(lines([plate], ViewDirection.isoSouthWest), isEmpty);
  });

  test('one axis through parts that touch, two through parts apart', () {
    ModelPiece up(double z) => plate.moved(
      Frame3(
        CadVec3(0, 0, z),
        const CadVec3(1, 0),
        const CadVec3(0, 1),
        CadVec3.unitZ,
      ),
    );
    final touching = lines([plate, up(10)], ViewDirection.front);
    expect(touching, hasLength(2));
    expect(touching.map(length), everyElement(closeTo(24, 1e-6)));
    expect(lines([up(10), plate], ViewDirection.front), hasLength(2));
    expect(lines([plate, up(50)], ViewDirection.front), hasLength(4));
    expect(lines([plate, up(50)], ViewDirection.top), hasLength(10));
  });

  test('a view keeps whether it has them', () {
    final view = ModelView(look: ViewDirection.top.frame, centers: true);
    final again = ModelView.fromJson(view.toJson());
    expect(again.centers, isTrue);
    expect(again.copyWith(centers: false).centers, isFalse);
    int count(ModelView v) =>
        v.draw([plate]).where((e) => e.props.layer == centerLayer).length;
    expect(count(again), 10);
    expect(count(again.copyWith(centers: false)), 0);
  });
}
