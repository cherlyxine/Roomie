import 'package:flutter/services.dart';
import '../widgets/ui.dart';
import '../widgets/scene.dart';
import 'quiet.dart';

Future<Data?> editProfile(BuildContext c, Data current) {
  final p = Data.from(current);
  return sheet<Data>(
    c,
    'Edit profile',
    (b, set) => [
      panel(
        [
          Scene([p], avatar: true),
          Center(child: txt('Drag to turn', 12)),
        ],
        color: sky.withAlpha(75),
        pad: 6,
      ),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Long hair')),
          ButtonSegment(value: false, label: Text('Short hair')),
        ],
        selected: {p['long']},
        onSelectionChanged: (v) => set(() => p['long'] = v.first),
      ),
      for (final key in ['skin', 'hair', 'outfit'])
        Row(
          children: [
            Expanded(
              child: txt(
                {'skin': 'Skin tone', 'hair': 'Hair', 'outfit': 'Outfit'}[key]!,
                13,
              ),
            ),
            for (int i = 0; i < 5; i++)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 38,
                  height: 44,
                ),
                onPressed: () => set(() => p[key] = i),
                icon: CircleAvatar(
                  radius: 15,
                  backgroundColor: key == 'skin'
                      ? Color(skins[i])
                      : key == 'hair'
                      ? Color(hairs[i])
                      : palette[i],
                  child: p[key] == i
                      ? const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                          size: 21,
                        )
                      : null,
                ),
              ),
          ],
        ),
      gap,
      TextFormField(
        initialValue: p['name'],
        decoration: const InputDecoration(labelText: 'Display name'),
        maxLength: 28,
        onChanged: (s) => set(() => p['name'] = s.trim()),
      ),
      TextFormField(
        initialValue: p['bio'],
        decoration: const InputDecoration(labelText: 'About me (optional)'),
        maxLength: 120,
        onChanged: (s) => p['bio'] = s.trim(),
      ),
      btn('Save changes', p['name'] == '' ? null : () => Navigator.pop(b, p)),
    ],
  );
}

void tour(BuildContext c, ValueChanged<int> tab) {
  int i = 0;
  const steps = [
    'Tasks',
    'Shopping',
    'Quiet hours',
    'Calendar',
    'Expenses',
    'Together',
    'Profile',
  ];
  const tips = [
    'Tap the 3D house to choose a room. Set one person for the week or assign chores separately.',
    'Add an item, then tap its circle to choose who will buy it.',
    'Set your quiet hours and run an optional 10-second sound check.',
    'Pick a date to add a visit or a shared plan.',
    'Choose who shares each bill and mark paid shares.',
    'Raise a topic and vote on a solution together.',
    'Edit your avatar, invite housemates and adjust preferences.',
  ];
  db.prefs.setBool('tour-${db.id}', false);
  sheet<void>(
    c,
    'Roomie tour',
    (b, set) => [
      panel([txt(steps[i], 22)], color: palette[i % 3]),
      txt('Step ${i + 1} of 7', 13),
      gap,
      LinearProgressIndicator(value: (i + 1) / 7),
      gap,
      txt(tips[i], 17),
      gap,
      Row(
        children: [
          if (i > 0)
            TextButton(
              onPressed: () => set(() => i--),
              child: const Text('Back'),
            ),
          const Spacer(),
          btn(i == 6 ? 'Finish tour' : 'Next', () {
            if (i == 6) {
              Navigator.pop(b);
            } else {
              set(() => i++);
            }
          }),
        ],
      ),
      TextButton(
        onPressed: () => Navigator.pop(b),
        child: const Text('Skip tour'),
      ),
    ],
  );
}

class Profile extends StatelessWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext context) => page('Profile', [
    panel([
      head(db.me['name'], face(db.uid)),
      Text(db.me['bio']),
      gap,
      btn('Edit profile', () async {
        final p = await editProfile(context, db.me);
        if (p != null) db.put(db.uid, p);
      }, color: Colors.white),
    ], color: sky),
    head(
      'Housemates',
      btn('Invite', () async {
        if (db.cloud) {
          await Clipboard.setData(ClipboardData(text: db.id));
          tell('Private invite code copied. Share it only with housemates.');
        } else {
          final name = await ask(context, 'Add local housemate');
          if (name != null) db.put(keygen(), starter(name, db.people.length));
        }
      }, icon: Icons.person_add_alt),
    ),
    if (db.cloud) SelectableText('Invite code  ${db.id}'),
    const InviteDrafts(),
    panel([
      for (final p in db.people)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: face(p['id']),
          title: Text(p['name']),
          subtitle: Text(p['bio']),
          onTap: () => showPerson(context, p),
        ),
    ]),
    head('Home settings'),
    panel([
      ListTile(
        title: Text(db.home['name']),
        leading: const Icon(Icons.home_outlined),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () async {
          final v = await ask(
            context,
            'Household name',
            initial: db.home['name'],
          );
          if (v != null) db.put('home', {'name': v});
        },
      ),
      ListTile(
        title: const Text('Roomie tour'),
        leading: const Icon(Icons.help_outline),
        onTap: () => tour(context, (_) {}),
      ),
      ListTile(
        title: const Text('House preferences'),
        leading: const Icon(Icons.dark_mode_outlined),
        onTap: () => push(context, const Quiet()),
      ),
      StatefulBuilder(
        builder: (c, set) => SwitchListTile(
          title: const Text('In-app alerts'),
          subtitle: const Text('Remind me about my chores when I open Roomie'),
          value: db.alerts,
          onChanged: (v) async {
            await db.prefs.setBool('alerts-${db.id}', v);
            if (c.mounted) set(() {});
          },
        ),
      ),
      TextButton(
        onPressed: () async {
          if (await confirm(
            context,
            db.cloud
                ? 'Leave this home? Your shared entries will remain.'
                : 'Delete this local household?',
          )) {
            await db.leave();
          }
        },
        child: Text(
          db.cloud ? 'Leave household' : 'Reset local demo',
          style: const TextStyle(color: rose),
        ),
      ),
    ]),
  ]);
}

void showPerson(BuildContext c, Data p) => sheet<void>(
  c,
  p['name'],
  (b, set) => [
    Scene([p], avatar: true),
    Text(p['bio']),
    gap,
    txt('This week'),
    for (final t in db.all('task').where((t) => owner(t) == p['id']))
      ListTile(
        title: Text(t['name']),
        leading: Icon(
          done(t) ? Icons.check_circle : Icons.radio_button_unchecked,
        ),
      ),
  ],
);

class InviteDrafts extends StatefulWidget {
  const InviteDrafts({super.key});
  @override
  State<InviteDrafts> createState() => _DraftsState();
}

class _DraftsState extends State<InviteDrafts> {
  @override
  Widget build(BuildContext context) {
    final key = 'drafts-${db.id}';
    final emails = db.prefs.getStringList(key) ?? [];
    if (emails.isEmpty) return const SizedBox.shrink();
    return panel([
      txt('Invite drafts'),
      for (final address in emails)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(address),
          subtitle: Text(db.cloud ? 'Copy invitation' : 'Copy email'),
          onTap: () async {
            await Clipboard.setData(
              ClipboardData(
                text: db.cloud
                    ? 'Join ${db.home["name"]} on Roomie with my private code ${db.id}'
                    : address,
              ),
            );
            tell('Copied. Send it privately to your housemate.');
          },
          trailing: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () async {
              emails.remove(address);
              await db.prefs.setStringList(key, emails);
              if (mounted) setState(() {});
            },
          ),
        ),
    ], color: mist);
  }
}
