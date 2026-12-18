import '../widgets/ui.dart';
import '../widgets/scene.dart';

Widget taskTile(BuildContext c, Data t, DateTime d, {bool edit = false}) =>
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(
        value: done(t, d),
        onChanged: (v) => db.put(t['id'], {'done_${week(d)}': v}),
      ),
      title: Text(
        t['name'],
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          decoration: done(t, d) ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text(
        db.name(owner(t, d)),
        style: const TextStyle(fontSize: 12),
      ),
      trailing: edit
          ? IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => editTask(c, t['room'], d, t),
            )
          : face(owner(t, d)),
    );
Future<void> editTask(
  BuildContext c,
  String room,
  DateTime d, [
  Data? t,
]) async {
  String name = t?['name'] ?? '',
      user = t?['who_${week(d)}'] ?? t?['who'] ?? '';
  await sheet<void>(
    c,
    t == null ? 'New weekly chore' : 'Edit chore',
    (b, set) => [
      TextFormField(
        initialValue: name,
        maxLength: 85,
        decoration: const InputDecoration(labelText: 'Task name'),
        onChanged: (v) => set(() => name = v.trim()),
      ),
      txt('Individual assignee this week'),
      gap,
      Wrap(
        spacing: 6,
        children: [
          for (final p in db.people)
            ChoiceChip(
              label: Text(p['name']),
              selected: p['id'] == user,
              onSelected: (v) => set(() => user = v ? p['id'] : ''),
            ),
        ],
      ),
      gap,
      const Text('A room assignment takes priority over individual choices.'),
      gap,
      btn(
        'Save task',
        name == ''
            ? null
            : () {
                db.put(t?['id'] ?? keygen(), {
                  'kind': 'task',
                  'name': name,
                  'room': room,
                  'who_${week(d)}': user,
                });
                Navigator.pop(b);
              },
      ),
      if (t != null)
        TextButton(
          onPressed: () async {
            if (await confirm(b, 'Delete this recurring chore?')) {
              db.remove(t['id']);
              if (b.mounted) Navigator.pop(b);
            }
          },
          child: txt('Delete task', 14, rose),
        ),
    ],
  );
}

class Tasks extends StatefulWidget {
  const Tasks({super.key});
  @override
  State<Tasks> createState() => _TasksState();
}

class _TasksState extends State<Tasks> {
  DateTime d = monday(DateTime.now());
  String? selected;
  @override
  Widget build(BuildContext context) {
    final rooms = db.all('room');
    final index = maxIndex(rooms.indexWhere((r) => r['id'] == selected));
    final floor = index ~/ 4;
    final visible = rooms.skip(floor * 4).take(4).toList();
    final r = rooms.isEmpty ? null : rooms[index];
    final tasks = db.all('task').where((t) => t['room'] == r?['id']).toList();
    final count = tasks.where((t) => done(t, d)).length;
    final w = 'owner_${week(d)}';
    void choose(Data row) => setState(() => selected = row['id']);
    return page(
      'Weekly rhythm',
      [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => setState(() => d = shift(d, -7)),
              icon: const Icon(Icons.chevron_left),
            ),
            Flexible(
              child: txt('${dateKey(d)}  –  ${dateKey(shift(d, 6))}', 14),
            ),
            IconButton(
              onPressed: () => setState(() => d = shift(d, 7)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (r != null) ...[
          panel([
            txt('Cleaning house plan', 19),
            txt(
              'Drag to rotate. Tap a label to choose a room.',
              12,
              ink,
              false,
            ),
            Scene(visible, floor: true, selected: r['id'], select: choose),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: floor == 0
                      ? null
                      : () => choose(rooms[index - index % 4 - 4]),
                  icon: const Icon(Icons.chevron_left),
                ),
                txt('Floor ${floor + 1} of ${(rooms.length / 4).ceil()}'),
                IconButton(
                  onPressed: floor * 4 + 4 >= rooms.length
                      ? null
                      : () => choose(rooms[floor * 4 + 4]),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Wrap(
              spacing: 5,
              children: [
                for (final v in visible)
                  ChoiceChip(
                    label: Text(v['name']),
                    selectedColor: sun,
                    selected: r == v,
                    onSelected: (_) => choose(v),
                  ),
              ],
            ),
          ], color: sky),
          panel([
            txt('$count of ${tasks.length} tasks done'),
            gap,
            LinearProgressIndicator(
              value: tasks.isEmpty ? 0 : count / tasks.length,
              color: ink,
            ),
          ], color: leaf),
          head(
            r['name'],
            Row(
              children: [
                IconButton(
                  onPressed: () async {
                    if (await confirm(
                      context,
                      'Delete this room and its chores?',
                    )) {
                      for (final t in tasks) {
                        await db.remove(t['id']);
                      }
                      await db.remove(r['id']);
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
                btn(
                  'Task',
                  () => editTask(context, r['id'], d),
                  icon: Icons.add,
                  color: ink,
                ),
              ],
            ),
          ),
          panel([
            txt('Weekly room assignee'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                (r[w] ?? '') == ''
                    ? 'Use individual assignments'
                    : db.name(r[w]),
              ),
              trailing: const Icon(Icons.expand_more),
              onTap: () async {
                final id = await assign(context);
                if (id != null) db.put(r['id'], {w: id});
              },
            ),
            const Text(
              'Applies to all chores in this room for the selected week.',
            ),
          ], color: mist),
          for (final t in tasks) taskTile(context, t, d, edit: true),
          if (tasks.isEmpty)
            const Text('No tasks yet. Add a chore to this room.'),
        ] else
          const Text('Add a room to get started.'),
      ],
      action: plus(() async {
        final name = await ask(context, 'Add a room');
        if (name != null) {
          final k = keygen();
          await db.put(k, {'name': name, 'kind': 'room'});
          if (mounted) setState(() => selected = k);
        }
      }),
    );
  }

  int maxIndex(int i) => i < 0 ? 0 : i;
}
