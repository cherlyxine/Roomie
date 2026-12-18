import '../widgets/ui.dart';
import '../widgets/scene.dart';
import 'profile.dart';
import 'tasks.dart';
import 'shopping.dart';
import 'expenses.dart';
import 'quiet.dart';

class Home extends StatelessWidget {
  final ValueChanged<int> go;
  const Home(this.go, {super.key});
  @override
  Widget build(BuildContext c) {
    final h = DateTime.now().hour;
    final mine = db.all('task').where((t) => owner(t) == db.uid).toList();
    Widget tile(
      String name,
      String hint,
      IconData icon,
      Color bg,
      VoidCallback tap,
    ) {
      final fg = bg == rose ? Colors.white : ink;
      return Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 17, color: ink),
                ),
                gap,
                txt(name, 15, fg),
                txt(hint, 12, fg, false),
              ],
            ),
          ),
        ),
      );
    }

    return page(
      'Good ${h < 12
          ? 'morning'
          : h < 18
          ? 'afternoon'
          : 'evening'}, ${db.me['name']}',
      [
        panel([
          head(
            db.home['name'],
            Chip(
              label: txt('${db.people.length} members', 11),
              backgroundColor: sun,
              side: BorderSide.none,
            ),
          ),
          Scene(db.people, open: () => go(1), select: (p) => showPerson(c, p)),
          txt('Drag to rotate • Tap the house for tasks', 12),
          gap,
          btn(
            'Customize me',
            () async {
              final p = await editProfile(c, db.me);
              if (p != null) db.put(db.uid, p);
            },
            icon: Icons.edit_outlined,
            color: Colors.white,
          ),
        ], color: sky),
        head(
          'Your tasks this week',
          TextButton(onPressed: () => go(1), child: const Text('See week ›')),
        ),
        panel([
          if (mine.isEmpty) const Text('No chores assigned to you.'),
          for (final t in mine) taskTile(c, t, DateTime.now()),
        ], pad: 10),
        head('Quick actions'),
        Row(
          children: [
            Expanded(
              child: tile(
                'Shopping',
                '${db.all("item").where((r) => r["done"] != true).length} items',
                Icons.shopping_cart_outlined,
                sun,
                () => push(c, Shopping()),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: tile(
                'Quiet hours',
                'Starts at ${clock(db.home["start"])}',
                Icons.dark_mode_outlined,
                leaf,
                () => push(c, Quiet()),
              ),
            ),
          ],
        ),
        gap,
        Row(
          children: [
            Expanded(
              child: tile(
                'Calendar',
                'House events',
                Icons.calendar_month_outlined,
                sky,
                () => go(2),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: tile(
                'Expenses',
                'Split a bill',
                Icons.receipt_long_outlined,
                cream,
                () => push(c, Expenses()),
              ),
            ),
          ],
        ),
        gap,
        tile(
          'Talk it out',
          '${db.all("topic").where((r) => r["resolved"] != true).length} open topics',
          Icons.chat_bubble_outline,
          rose,
          () => go(3),
        ),
        gap,
        panel([
          txt('A gentle check-in can make all the difference.', 13),
        ], color: rose.withAlpha(25)),
      ],
      action: Image.asset('assets/logo.png', width: 48),
    );
  }
}
