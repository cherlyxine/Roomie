import '../widgets/ui.dart';

class Expenses extends StatelessWidget {
  const Expenses({super.key});
  void bill(BuildContext c) {
    final selected = db.people.map((p) => p['id'] as String).toSet();
    String name = '';
    int total = 0;
    sheet<void>(
      c,
      'New bill',
      (b, set) => [
        TextField(
          decoration: const InputDecoration(labelText: 'Bill name'),
          onChanged: (v) => set(() => name = v.trim()),
        ),
        gap,
        TextField(
          decoration: const InputDecoration(labelText: 'Total amount (USD)'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => set(() {
            final s = v.replaceAll(',', '.');
            final n = double.tryParse(s);
            total =
                n == null ||
                    !n.isFinite ||
                    n <= 0 ||
                    n > 9999999 ||
                    !RegExp(r'^\d+([.]\d{0,2})?$').hasMatch(s)
                ? 0
                : (n * 100).round();
          }),
        ),
        gap,
        txt('Split equally among'),
        for (final p in db.people)
          CheckboxListTile(
            value: selected.contains(p['id']),
            title: Text(p['name']),
            secondary: face(p['id']),
            subtitle: selected.contains(p['id'])
                ? Text(
                    money(
                      share(
                        total,
                        selected.length,
                        selected.toList().indexOf(p['id']),
                      ),
                    ),
                  )
                : null,
            onChanged: (v) => set(() {
              if (v == true) {
                selected.add(p['id']);
              } else {
                selected.remove(p['id']);
              }
            }),
          ),
        btn(
          'Save bill',
          name == '' || selected.isEmpty || total < selected.length
              ? null
              : () {
                  db.put(keygen(), {
                    'kind': 'bill',
                    'name': name,
                    'total': total,
                    'users': selected.toList(),
                    'names': {for (final k in selected) k: db.name(k)},
                  });
                  Navigator.pop(b);
                },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: db,
    builder: (c, _) {
      final bills = db.all('bill').reversed;
      int outstanding = 0;
      for (final t in bills) {
        final List users = t['users'];
        for (int i = 0; i < users.length; i++) {
          if (t['paid_${users[i]}'] != true) {
            outstanding += share(t['total'], users.length, i);
          }
        }
      }
      return page('Expenses', [
        panel([
          txt('Household outstanding'),
          txt(money(outstanding), 30),
          gap,
          SizedBox(
            width: double.infinity,
            child: btn('Add a bill', () => bill(c), icon: Icons.add),
          ),
        ], color: sky),
        if (bills.isEmpty)
          const Text(
            'No bills yet. Add a bill to split the cost and track who’s paid.',
          ),
        for (final t in bills)
          panel([
            head(
              t['name'],
              IconButton(
                onPressed: () async {
                  if (await confirm(c, 'Remove this bill?')) db.remove(t['id']);
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ),
            txt(money(t['total'])),
            gap,
            txt('Tick each share once paid', 12),
            for (final k in t['users'])
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: t['paid_$k'] == true,
                title: Text(t['names'][k]),
                subtitle: Text(
                  money(
                    share(t['total'], t['users'].length, t['users'].indexOf(k)),
                  ),
                ),
                onChanged: (v) => db.put(t['id'], {'paid_$k': v}),
              ),
          ]),
      ], action: plus(() => bill(c)));
    },
  );
}
