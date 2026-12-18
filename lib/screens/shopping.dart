import '../widgets/ui.dart';

class Shopping extends StatefulWidget {
  const Shopping({super.key});
  @override
  State<Shopping> createState() => _ShoppingState();
}

class _ShoppingState extends State<Shopping> {
  final input = TextEditingController();
  String filter = 'all';
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void add() {
    final name = input.text.trim();
    if (name.isEmpty) return;
    db.put(keygen(), {
      'name': name,
      'kind': 'item',
      'done': false,
      'who': filter == 'all' ? db.uid : filter,
    });
    input.clear();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: db,
    builder: (c, _) {
      final items =
          db
              .all('item')
              .where((e) => filter == 'all' || e['who'] == filter)
              .toList()
            ..sort(
              (a, b) => (a['done'] == b['done'])
                  ? 0
                  : a['done'] == true
                  ? 1
                  : -1,
            );
      return page('Shopping list', [
        txt('${items.where((t) => t["done"] != true).length} items left', 14),
        gap,
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: input,
                onSubmitted: (_) => add(),
                decoration: const InputDecoration(
                  hintText: 'Add milk, bread, fruit…',
                ),
              ),
            ),
            plus(add),
          ],
        ),
        gap,
        Wrap(
          spacing: 6,
          children: [
            for (final k in [
              'all',
              ...db.people.map((p) => p['id'] as String),
              '',
            ])
              ChoiceChip(
                selected: filter == k,
                label: Text(k == 'all' ? 'Everyone' : db.name(k)),
                onSelected: (_) => setState(() => filter = k),
              ),
          ],
        ),
        gap,
        if (items.isEmpty) const Text('No items here yet.'),
        for (final t in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Checkbox(
              value: t['done'],
              onChanged: (v) => db.put(t['id'], {'done': v}),
            ),
            title: Text(
              t['name'],
              style: TextStyle(
                decoration: t['done'] ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Text(db.name(t['who'])),
            onTap: () async {
              final name = await ask(c, 'Edit item', initial: t['name']);
              if (name != null) db.put(t['id'], {'name': name});
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Assign buyer',
                  onPressed: () async {
                    final k = await assign(c);
                    if (k != null) db.put(t['id'], {'who': k});
                  },
                  icon: face(t['who']),
                ),
                IconButton(
                  onPressed: () => db.remove(t['id']),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        gap,
        panel([
          txt('Tap a circle to choose who buys an item.', 13),
        ], color: sun),
      ]);
    },
  );
}
