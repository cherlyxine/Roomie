import '../widgets/ui.dart';

class Together extends StatelessWidget {
  const Together({super.key});
  void add(BuildContext c) {
    String name = '', detail = '';
    sheet<void>(
      c,
      'New topic',
      (b, set) => [
        TextField(
          maxLength: 120,
          decoration: const InputDecoration(hintText: 'What’s on your mind?'),
          onChanged: (v) => set(() => name = v.trim()),
        ),
        TextField(
          maxLength: 350,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Suggest a solution (optional)',
          ),
          onChanged: (v) => detail = v.trim(),
        ),
        btn(
          'Share with the house',
          name == ''
              ? null
              : () {
                  db.put(keygen(), {
                    'kind': 'topic',
                    'who': db.uid,
                    'name': name,
                    'detail': detail,
                  });
                  Navigator.pop(b);
                },
          color: ink,
        ),
      ],
    );
  }

  Widget topic(BuildContext c, Data t) {
    final resolved = t['resolved'] == true;
    final v = 'v_${db.uid}';
    final comments = db.all('comment').where((r) => r['topic'] == t['id']);
    Widget vote(int value, String label) {
      final n = db.people.where((p) => t['v_${p["id"]}'] == value).length;
      return Expanded(
        child: btn(
          '$label  $n',
          () => db.put(t['id'], {v: t[v] == value ? 0 : value}),
          color: t[v] == value ? sun : mist,
        ),
      );
    }

    return panel([
      Row(
        children: [
          face(t['who']),
          const SizedBox(width: 10),
          Expanded(child: txt(db.name(t['who']), 14)),
          Chip(
            label: txt(resolved ? 'RESOLVED' : 'OPEN', 10),
            backgroundColor: resolved ? leaf : sun,
            side: BorderSide.none,
          ),
        ],
      ),
      gap,
      txt(t['name'], 18),
      gap,
      if (t['detail'] != '')
        panel([txt('SUGGESTED SOLUTION', 10), Text(t['detail'])], color: sky),
      if (!resolved) ...[
        txt('Would this work for you?', 13),
        gap,
        Row(
          children: [
            vote(1, 'Works for me'),
            const SizedBox(width: 5),
            vote(2, 'Let’s discuss'),
          ],
        ),
      ],
      for (final r in comments)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: face(r['who']),
          title: Text(r['name']),
          subtitle: Text(db.name(r['who'])),
        ),
      Wrap(
        children: [
          if (!resolved)
            TextButton(
              onPressed: () async {
                final msg = await ask(c, 'Add a comment');
                if (msg != null) {
                  db.put(keygen(), {
                    'name': msg,
                    'kind': 'comment',
                    'who': db.uid,
                    'topic': t['id'],
                  });
                }
              },
              child: const Text('Comment'),
            ),
          TextButton(
            onPressed: () => db.put(t['id'], {'resolved': !resolved}),
            child: Text(resolved ? 'Reopen' : 'Resolve'),
          ),
        ],
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final topics = db.all('topic').reversed;
    return page('Together', [
      panel([
        txt('♡  Talk about it, kindly', 18, Colors.white),
        gap,
        txt(
          'Share how you feel, suggest a next step, and find what works for everyone.',
          14,
          Colors.white,
          false,
        ),
      ], color: rose),
      head('House topics'),
      if (topics.isEmpty) const Text('Use + to start a conversation.'),
      for (final t in topics.where((t) => t['resolved'] != true))
        topic(context, t),
      ExpansionTile(
        title: const Text('Resolved topics'),
        children: [
          for (final t in topics.where((t) => t['resolved'] == true))
            topic(context, t),
        ],
      ),
    ], action: plus(() => add(context)));
  }
}
