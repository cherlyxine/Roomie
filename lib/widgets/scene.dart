import 'dart:math';
import 'ui.dart';

// Coordinates: x right, y up, z toward the viewer. Orthographic camera.
typedef V = (double, double, double);

class Scene extends StatefulWidget {
  final List<Data> objects;
  final ValueChanged<Data>? select;
  final VoidCallback? open;
  final bool floor, avatar;
  final String? selected;
  const Scene(
    this.objects, {
    super.key,
    this.select,
    this.open,
    this.floor = false,
    this.avatar = false,
    this.selected,
  });
  @override
  State<Scene> createState() => _SceneState();
}

class _SceneState extends State<Scene> {
  late double angle = widget.avatar ? 0 : -.49;
  @override
  Widget build(BuildContext context) {
    final painter = World(widget, angle);
    return Semantics(
      label: widget.avatar
          ? 'Rotate avatar'
          : widget.floor
          ? 'Choose a room'
          : 'Open rooms and tasks',
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (d) =>
            setState(() => angle += d.delta.dx * .012),
        onTapUp: (d) {
          for (final hit in painter.hits.reversed) {
            if (hit.$1.contains(d.localPosition)) {
              widget.select?.call(hit.$2);
              return;
            }
          }
          widget.open?.call();
        },
        child: CustomPaint(
          size: Size(double.infinity, widget.avatar ? 155 : 235),
          painter: painter,
        ),
      ),
    );
  }
}

class World extends CustomPainter {
  final Scene scene;
  final double a;
  World(this.scene, this.a);
  final hits = <(Rect, Data)>[];
  late Canvas canvas;
  late double scale, tilt;
  late Offset origin;
  double depth(double x, double z) => z * cos(a) - x * sin(a);
  Offset point(double x, double y, double z) =>
      origin +
      Offset(x * cos(a) + z * sin(a), depth(x, z) * sin(tilt) - y * cos(tilt)) *
          scale;
  Offset p(V v) => point(v.$1, v.$2, v.$3);
  Color shade(Color c, double f) =>
      Color.lerp(c, f > 0 ? Colors.white : Colors.black, f.abs())!;
  void face(List<V> vs, Color c) {
    final path = Path()..addPolygon(vs.map(p).toList(), true);
    canvas.drawPath(path, Paint()..color = c);
    canvas.drawPath(
      path,
      Paint()
        ..color = c
        ..strokeWidth = .45
        ..style = PaintingStyle.stroke,
    );
  }

  void box(
    double x,
    double y,
    double z,
    double w,
    double h,
    double d,
    Color c,
  ) {
    final l = x - w / 2, r = x + w / 2, b = z - d / 2, f = z + d / 2, t = y + h;
    final n = cos(a) > 0 ? f : b, s = sin(a) < 0 ? r : l;
    face([(l, y, n), (r, y, n), (r, t, n), (l, t, n)], shade(c, -.06));
    face([(s, y, b), (s, y, f), (s, t, f), (s, t, b)], shade(c, -.22));
    face([(l, t, b), (r, t, b), (r, t, f), (l, t, f)], shade(c, .12));
  }

  void cylinder(double x, double y, double z, double r, double h, Color c) {
    final top = <V>[];
    for (var i = 0; i < 32; i++) {
      final u = i * pi / 16, v = u + pi / 16;
      final m = x + r * cos(u),
          n = z + r * sin(u),
          o = x + r * cos(v),
          q = z + r * sin(v);
      top.add((m, y + h, n));
      if (depth(m - x, n - z) + depth(o - x, q - z) > 0) {
        face([
          (m, y, n),
          (o, y, q),
          (o, y + h, q),
          (m, y + h, n),
        ], shade(c, -.12 - .12 * cos(u)));
      }
    }
    face(top, shade(c, .12));
  }

  void house() {
    box(0, 0, -.8, 4, 2.1, 3.2, const Color(0xfffff3d9));
    if (cos(a) > 0) {
      box(0, 0, .82, .78, 1.58, .08, rose);
      box(.23, .72, .88, .1, .1, .08, sun);
      for (final x in [-1.25, 1.25]) {
        box(x, .7, .82, .88, .96, .08, Colors.white);
        box(x, .77, .87, .72, .8, .04, sky);
        box(x, .77, .9, .07, .8, .03, Colors.white);
        box(x, 1.14, .91, .72, .07, .03, Colors.white);
      }
    }
    final n = cos(a) > 0 ? 1.0 : -2.6;
    face([(-2.2, 2.1, n), (2.2, 2.1, n), (0.0, 3.65, n)], cream);
    for (final i in (sin(a) < 0 ? [-1, 1] : [1, -1])) {
      final x = i * 2.35;
      face([
        (x, 2.05, -2.8),
        (x, 2.05, 1.2),
        (0.0, 3.75, 1.2),
        (0.0, 3.75, -2.8),
      ], i == 1 ? ink : const Color(0xff303c54));
    }
    box(1.15, 3, -1.6, .48, 1, .48, leaf);
    box(1.15, 3.92, -1.6, .57, .16, .57, leaf);
  }

  void person(double x, double z, Data r) {
    final skin = Color(skins[r['skin']]), hair = Color(hairs[r['hair']]);
    final shirt = palette[r['outfit']];
    final long = r['long'] == true;
    final near = sin(a) > 0 ? -1.0 : 1.0;
    final front = cos(a);
    canvas.save();
    final base = point(x, 0, z);
    canvas.translate(base.dx, base.dy);
    canvas.scale(scale);
    Offset pos(double u, double y, double w) => Offset(
      u * cos(a) + w * sin(a),
      depth(u, w) * sin(tilt) - y * cos(tilt),
    );

    // Project vertically aligned spheroids into the orthographic camera.
    void oval(
      Offset center,
      double rx,
      double ry,
      Color color, {
      double roll = 0,
    }) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(roll);
      canvas.scale(rx, ry);
      const bounds = Rect.fromLTWH(-1, -1, 2, 2);
      final fill = RadialGradient(
        center: const Alignment(-.36, -.52),
        radius: .86,
        colors: [shade(color, .24), color, shade(color, -.29)],
        stops: const [0, .5, 1],
      );
      canvas.drawOval(bounds, Paint()..shader = fill.createShader(bounds));
      canvas.restore();
    }

    void ball(
      double u,
      double y,
      double w,
      double radius,
      double height,
      Color color,
    ) {
      final ry = sqrt(pow(height * cos(tilt), 2) + pow(radius * sin(tilt), 2));
      oval(pos(u, y, w), radius, ry, color);
    }

    void stroke(
      Offset start,
      Offset control,
      Offset end,
      Color color,
      double width,
    ) {
      canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width,
      );
    }

    canvas.drawOval(
      const Rect.fromLTWH(-.54, -.093, 1.08, .21),
      Paint()..color = ink.withAlpha(36),
    );
    for (final side in [-near, near]) {
      ball(side * .142, .345, 0, .118, .296, const Color(0xff34435b));
      ball(side * .142, .097, .055, .139, .093, Colors.white);
      ball(side * .142, .127, .064, .136, .092, shade(shirt, -.17));
    }
    void arm(double side) {
      ball(side * .352, .803, .012, .082, .211, skin);
      ball(side * .357, .636, .038, .09, .101, skin);
      oval(
        pos(side * .30, .971, 0),
        .119,
        .174,
        shirt,
        roll: side * .31 * front,
      );
    }

    void locks() {
      if (!long) return;
      for (final i in [-2, -1, 0, 1, 2]) {
        ball(
          .174 * i,
          1.30,
          -.31 + .048 * i * i,
          .144,
          .423 - .018 * i.abs(),
          shade(hair, -.1),
        );
      }
    }

    if (front >= 0) locks();
    arm(-near);
    ball(0, .565, 0, .276, .159, ink);
    ball(0, .837, 0, .30, .368, shirt);
    if (front > .35) {
      final badge = pos(0, .86, .297);
      oval(badge, .073 * front, .073, Colors.white);
      stroke(
        badge + Offset(-.032 * front, 0),
        badge + Offset(-.008 * front, .064),
        badge + Offset(.04 * front, -.031),
        ink,
        .016,
      );
    }
    if (front < 0) locks();
    arm(near);
    ball(0, 1.177, 0, .128, .145, shade(skin, -.1));
    const radius = .434;
    final head = pos(0, 1.558, 0);
    for (final side in [-1, 1]) {
      ball(side * .423, 1.51, 0, .077, .097, skin);
    }
    oval(head, radius, radius, skin);
    // Keep details on the visible hemisphere throughout a full turn.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: head, radius: radius)),
    );
    Offset surface(double longitude, double latitude) {
      final ring = radius * cos(latitude);
      return pos(
        ring * sin(longitude),
        1.558 + radius * sin(latitude),
        ring * cos(longitude),
      );
    }

    for (final side in [-1, 1]) {
      final lon = .39 * side;
      final visible = cos(a + lon);
      if (visible <= 0) continue;
      final eye = surface(lon, -.065);
      final w = .044 * sqrt(visible);
      oval(eye, w, .061, const Color(0xff231b25));
      canvas.drawCircle(
        eye + Offset(-w * .26, -.023),
        w * .30,
        Paint()..color = Colors.white,
      );
      final brow = surface(lon, .204);
      final spread = .064 * visible;
      stroke(
        brow - Offset(spread, 0),
        brow + const Offset(0, -.035),
        brow + Offset(spread, 0),
        shade(hair, -.34),
        .023,
      );
      if (cos(a + .60 * side) > 0) {
        oval(
          surface(.60 * side, -.30),
          .064 * cos(a + .60 * side),
          .034,
          Color.lerp(skin, rose, .29)!,
        );
      }
    }
    if (front > .2) {
      stroke(
        surface(-.18, -.398),
        surface(0, -.56),
        surface(.18, -.398),
        const Color(0xff562e2b),
        .024,
      );
    }
    canvas.restore();
    if (front > 0) ball(0, 1.461, .42, .045, .04, shade(skin, -.065));
    // Hair follows the skull. The back rises above the face as it rotates away.
    final tufts = <(double, double, double, double)>[];
    for (var i = 0; i < 24; i++) {
      final u = 2 * pi * i / 24;
      final back = (1 - cos(u)) / 2;
      final h = 1.862 - .39 * back * back;
      final ring = .295 + .047 * back;
      tufts.add((ring * sin(u), h, ring * cos(u), .14 + .26 * back * back));
    }
    tufts.sort((l, r) => depth(l.$1, l.$3).compareTo(depth(r.$1, r.$3)));
    if (front < 0) ball(0, 1.56, -.21, .37, .398, hair);
    ball(0, 1.902, 0, .367, .192, hair);
    for (final (u, y, w, h) in tufts) {
      if (depth(u, w) < -.055) continue;
      ball(u, y, w, .136, h, hair);
    }
    if (front > 0) {
      oval(pos(-.11, 1.893, .278), .242, .119, hair, roll: -.36 * front);
      oval(pos(.16, 1.891, .237), .182, .118, hair, roll: .48 * front);
    }
    canvas.restore();
  }

  void room(double x, double z, Data r) {
    final name = r['name'].toString().toLowerCase();
    box(
      x,
      0,
      z,
      3.94,
      .18,
      3.94,
      scene.selected == r['id'] ? cream : const Color(0xfff8ecdc),
    );
    box(x, .18, z - 1.89, 4, .72, .13, Colors.white);
    box(x - 1.9, .18, z, .13, .72, 4, Colors.white);
    if (name.contains('living')) {
      box(x, .2, z + .5, 2.8, .03, 1.45, sky);
      box(x, .2, z - 1, 2.7, .58, 1, rose);
      box(x, .72, z - 1.4, 2.7, .68, .26, rose);
      for (final i in [-1.2, 1.2]) {
        box(x + i, .58, z - 1, .28, .5, 1, rose);
      }
      cylinder(x, .2, z + .35, .62, .48, cream);
    } else if (name.contains('bath')) {
      box(x, .2, z - 1, 2.7, .67, 1.12, Colors.white);
      box(x, .87, z - 1, 2.37, .05, .87, sky);
      cylinder(x + 1, .2, z + .67, .45, .5, Colors.white);
    } else if (name.contains('bin')) {
      for (int j = 0; j < 3; j++) {
        box(x + j - 1, .22, z - .67, .82, 1, .87, palette[j]);
        box(x + j - 1, 1.22, z - .67, .92, .16, .97, ink);
      }
    } else {
      box(x, .2, z - 1.21, 3.5, .9, 1, leaf);
      box(x, 1.1, z - 1.21, 3.63, .13, 1.1, Colors.white);
      box(x - .6, 1.24, z - 1.21, .95, .03, .69, ink);
      box(x + 1, .2, z - .96, 1, 1.85, 1.1, sky);
    }
  }

  @override
  void paint(Canvas c, Size s) {
    canvas = c;
    hits.clear();
    tilt = scene.floor
        ? .65
        : scene.avatar
        ? .18
        : .36;
    scale = scene.avatar
        ? min(61.0, s.width / 1.24)
        : min(s.width / 11.9, scene.floor ? 29 : 28);
    origin = Offset(
      s.width / 2,
      scene.avatar
          ? 138
          : scene.floor
          ? 125
          : 148,
    );
    if (scene.avatar) {
      person(0, 0, scene.objects.first);
      return;
    }
    if (scene.floor) {
      box(0, -.27, 0, 8.34, .27, 8.34, ink);
    } else {
      cylinder(0, -.28, 0, 5.25, .28, const Color(0xffffd749));
    }
    final objects = <(double, double, Data?)>[if (!scene.floor) (0, -.8, null)];
    for (int i = 0; i < scene.objects.length; i++) {
      final t =
          (i - (scene.objects.length - 1) / 2) *
          min(.63, 4.7 / max(1, scene.objects.length));
      objects.add(
        scene.floor
            ? ((i % 2) * 4.0 - 2, (i ~/ 2) * 4.0 - 2, scene.objects[i])
            : (3.75 * sin(t), 3.7 * cos(t), scene.objects[i]),
      );
    }
    objects.sort((u, v) => depth(u.$1, u.$2).compareTo(depth(v.$1, v.$2)));
    for (final (x, z, r) in objects) {
      if (r == null) {
        house();
        continue;
      }
      if (scene.floor) {
        room(x, z, r);
      } else {
        person(x, z, r);
      }
    }
    for (final (x, z, r) in objects) {
      if (r == null) continue;
      final center = point(x, scene.floor ? .42 : -.42, z);
      final text = TextPainter(
        text: TextSpan(
          text: r['id'] == db.uid ? 'You' : r['name'],
          style: const TextStyle(
            color: ink,
            fontWeight: FontWeight.bold,
            fontFamily: 'DM',
            fontSize: 10,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: scene.floor ? 78 : 45);
      final rect = Rect.fromCenter(
        center: center,
        width: text.width + 13,
        height: 22,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(11)),
        Paint()
          ..color = r['id'] == (scene.floor ? scene.selected : db.uid)
              ? sun
              : Colors.white,
      );
      text.paint(c, center - Offset(text.width / 2, text.height / 2));
      hits.add((
        scene.floor
            ? rect.inflate(9)
            : rect.expandToInclude(
                Rect.fromCenter(
                  center: point(x, 1, z),
                  width: scale,
                  height: scale * 2,
                ),
              ),
        r,
      ));
    }
  }

  @override
  bool shouldRepaint(World oldDelegate) => true;
}
