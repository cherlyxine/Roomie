import 'package:flutter/material.dart';
import '../services/store.dart';
export 'package:flutter/material.dart';
export '../services/store.dart';

const ink = Color(0xff192535),
    sun = Color(0xfff6b900),
    sky = Color(0xff90a9d1),
    leaf = Color(0xff60b477),
    rose = Color(0xffcf3042),
    cream = Color(0xffffebac),
    mist = Color(0xfff4f6fa);
const palette = [sky, sun, leaf, rose, ink];
const skins = [0xffffdfbb, 0xffefba90, 0xffc48559, 0xff965c39, 0xff603721];
const hairs = [0xff201c1e, 0xff573324, 0xff835338, 0xffba7537, 0xffedc486];
Text txt(String s, [double size = 15, Color color = ink, bool bold = true]) =>
    Text(
      s,
      style: TextStyle(
        fontSize: size,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    );
const gap = SizedBox(height: 14);
Widget panel(
  List<Widget> children, {
  Color color = Colors.white,
  double pad = 15,
}) => Container(
  width: double.infinity,
  padding: EdgeInsets.all(pad),
  margin: const EdgeInsets.only(bottom: 14),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(21),
    border: Border.all(color: ink.withAlpha(17)),
    boxShadow: [
      BoxShadow(
        color: ink.withAlpha(8),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  ),
  child: Material(
    type: MaterialType.transparency,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  ),
);
Widget btn(
  String label,
  VoidCallback? go, {
  Color color = sun,
  IconData? icon,
}) => FilledButton(
  onPressed: go,
  style: FilledButton.styleFrom(
    backgroundColor: color,
    foregroundColor: color == ink || color == rose ? Colors.white : ink,
    minimumSize: const Size(0, 46),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
      Flexible(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    ],
  ),
);
Widget head(String title, [Widget? action]) => Padding(
  padding: const EdgeInsets.only(bottom: 12, top: 6),
  child: Row(
    children: [
      Expanded(child: txt(title, 21)),
      ?action,
    ],
  ),
);
Widget plus(VoidCallback go) => IconButton.filled(
  style: IconButton.styleFrom(backgroundColor: sun, foregroundColor: ink),
  onPressed: go,
  icon: const Icon(Icons.add),
);
Widget page(String name, List<Widget> items, {Widget? action}) => ListView(
  padding: const EdgeInsets.fromLTRB(17, 12, 17, 40),
  children: [
    Row(
      children: [
        Expanded(child: txt(name, 27)),
        ?action,
      ],
    ),
    gap,
    ...items,
  ],
);
void push(BuildContext c, Widget content) => Navigator.push(
  c,
  MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(toolbarHeight: 40),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: db,
          builder: (_, _) =>
              db.ready ? Builder(builder: (c) => content) : const SizedBox(),
        ),
      ),
    ),
  ),
);
Widget face(dynamic id) {
  final r = db.rows[id];
  final i = r?['outfit'] ?? 0;
  return CircleAvatar(
    radius: 16,
    backgroundColor: r == null ? mist : palette[i],
    child: txt(
      r == null ? '–' : (r['name'] as String).characters.first.toUpperCase(),
      13,
      i >= 3 ? Colors.white : ink,
    ),
  );
}

Future<T?> sheet<T>(
  BuildContext c,
  String title,
  List<Widget> Function(BuildContext, StateSetter) build,
) => showModalBottomSheet<T>(
  context: c,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.white,
  builder: (ctx) => StatefulBuilder(
    builder: (b, set) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        26 + MediaQuery.viewInsetsOf(b).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          head(
            title,
            IconButton(
              onPressed: () => Navigator.pop(b),
              icon: const Icon(Icons.close),
            ),
          ),
          ...build(b, set),
        ],
      ),
    ),
  ),
);
Future<String?> ask(BuildContext c, String label, {String initial = ''}) {
  String v = initial;
  return sheet<String>(
    c,
    label,
    (b, set) => [
      TextFormField(
        initialValue: v,
        maxLength: 100,
        autofocus: true,
        onChanged: (s) => set(() => v = s.trim()),
      ),
      gap,
      btn('Save', v.isEmpty ? null : () => Navigator.pop(b, v)),
    ],
  );
}

Future<bool> confirm(BuildContext c, String label) async =>
    await sheet<bool>(
      c,
      label,
      (b, set) => [btn('Confirm', () => Navigator.pop(b, true), color: rose)],
    ) ??
    false;
Future<String?> assign(BuildContext c) => sheet<String>(
  c,
  'Assign to',
  (b, _) => [
    for (final p in db.people)
      ListTile(
        leading: face(p['id']),
        title: Text(p['name']),
        onTap: () => Navigator.pop(b, p['id']),
      ),
    ListTile(
      title: const Text('Unassigned'),
      onTap: () => Navigator.pop(b, ''),
    ),
  ],
);
String clock(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
String money(int cents) => r'$' + (cents / 100).toStringAsFixed(2);
