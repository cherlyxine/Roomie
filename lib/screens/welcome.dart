import '../widgets/ui.dart';
import 'profile.dart';

class Welcome extends StatefulWidget {
  const Welcome({super.key});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  int step = 0;
  final invites = <String>[];
  final address = TextEditingController();
  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  void addEmail() {
    final email = address.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+[.][^@\s]+$').hasMatch(email)) {
      tell('Enter a valid email address.');
      return;
    }
    setState(() {
      if (!invites.contains(email)) invites.add(email);
      address.clear();
    });
  }

  bool busy = false;
  String title = '', code = '', error = '';
  Future<void> start({bool demo = false, bool join = false}) async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await db.enter(
        demo ? 'Maple House' : title,
        code: join ? code : null,
        demo: demo,
        invites: demo || join ? [] : invites,
      );
    } catch (e) {
      if (mounted) {
        setState(
          () => error =
              'Check your invite code, connection and Firebase permissions.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = db.draft['name'] != '';
    if (busy) return const Center(child: CircularProgressIndicator());
    if (step == 0) {
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(23, 12, 23, 16),
            sliver: SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _WelcomeArt(),
                  Center(child: txt('A happier home, together', 13)),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: txt('Welcome to Roomie', 36),
                  ),
                  const SizedBox(height: 6),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'Share the chores, plan the fun, and turn little problems into kind conversations.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, height: 1.5, color: ink),
                    ),
                  ),
                  gap,
                  Row(
                    spacing: 8,
                    children: [
                      for (final item in [
                        ('Share chores', leaf),
                        ('Plan together', sky),
                        ('Talk it out', rose),
                      ])
                        Expanded(
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 4,
                            ),
                            decoration: BoxDecoration(
                              color: item.$2.withAlpha(
                                item.$2 == rose
                                    ? 24
                                    : item.$2 == sky
                                    ? 82
                                    : 50,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: txt(item.$1, 13),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: Icon(
                        db.cloud ? Icons.cloud_outlined : Icons.phone_android,
                        size: 15,
                      ),
                      label: txt(db.cloud ? 'Firebase' : 'On device', 12),
                      onPressed: () async {
                        final choice = await showModalBottomSheet<bool>(
                          context: context,
                          builder: (_) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final cloud in [false, true])
                                  ListTile(
                                    title: Text(
                                      cloud ? 'Firebase' : 'On device',
                                    ),
                                    subtitle: Text(
                                      cloud
                                          ? 'Anonymous sign-in • Sync with invited housemates.'
                                          : 'Local mode • Data stays on this device.',
                                    ),
                                    trailing: db.cloud == cloud
                                        ? const Icon(Icons.check)
                                        : null,
                                    onTap: () => Navigator.pop(context, cloud),
                                  ),
                              ],
                            ),
                          ),
                        );
                        if (!mounted || choice == null || choice == db.cloud) {
                          return;
                        }
                        setState(() => busy = true);
                        try {
                          await db.mode(choice);
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                    ),
                  ),
                  if (db.failure != null) txt(db.failure!, 12, rose),
                  btn(
                    'Create a household',
                    db.failure != null ? null : () => setState(() => step = 1),
                    icon: Icons.add,
                  ),
                  const SizedBox(height: 6),
                  btn(
                    'I have an invite code',
                    db.failure != null
                        ? null
                        : () async {
                            if (db.cloud && !valid) {
                              final p = await editProfile(context, db.draft);
                              if (p == null || !mounted) return;
                              db.draft = p;
                            }
                            setState(() {
                              code = '';
                              step = 4;
                            });
                          },
                    color: sky,
                  ),
                  const SizedBox(height: 9),
                  Center(
                    child: txt(
                      'Thoughtful homes start with good communication.',
                      11,
                      ink,
                      false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 20),
      children: [
        Row(
          children: [
            TextButton.icon(
              onPressed: () => setState(() {
                error = '';
                step = step == 4 ? 0 : step - 1;
              }),
              label: const Text('Back'),
              icon: const Icon(Icons.chevron_left),
            ),
            const Spacer(),
            Image.asset('assets/logo.png', height: 50),
          ],
        ),
        gap,
        if (step < 4) ...[
          Row(
            spacing: 8,
            children: [
              for (final (i, label) in [
                'Name your home',
                'Invite roomies',
                'Review',
              ].indexed)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: i < step ? ink : sky,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: txt(label, 13, ink, i == step - 1),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          gap,

          gap,
        ],
        if (step == 1) ...[
          OutlinedButton(
            onPressed: () async {
              final p = await editProfile(context, db.draft);
              if (p != null && mounted) setState(() => db.draft = p);
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 54),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              side: BorderSide(color: ink.withAlpha(40)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              spacing: 9,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: sky,
                  child: valid
                      ? txt(
                          (db.draft['name'] as String).characters.first
                              .toUpperCase(),
                          14,
                        )
                      : const Icon(Icons.person_outline, color: ink, size: 18),
                ),
                Expanded(
                  child: txt(
                    valid ? db.draft['name'] : 'Set up your profile',
                    13,
                  ),
                ),
                const Icon(Icons.edit_outlined, size: 15),
                txt('Edit profile', 13),
              ],
            ),
          ),
          const SizedBox(height: 9),
        ],
        panel([
          if (step == 1 || step == 4)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: sun,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                step == 1 ? Icons.home_outlined : Icons.people_outline,
                size: 21,
              ),
            ),
          if (step == 1) ...[
            head('Give your home a name'),
            const Text(
              'Pick a name your roomies will recognize. It will appear across your house.',
            ),
            gap,
            TextFormField(
              initialValue: title,
              maxLength: 45,
              decoration: const InputDecoration(
                counterText: '',
                filled: false,
                border: OutlineInputBorder(),
                labelText: 'Household name',
                hintText: 'e.g. Maple House',
              ),
              onChanged: (v) => setState(() => title = v.trim()),
            ),
            gap,
            SizedBox(
              width: double.infinity,
              child: btn(
                'Continue',
                title.isEmpty
                    ? null
                    : () async {
                        if (!valid) {
                          final p = await editProfile(context, db.draft);
                          if (p == null || !mounted) return;
                          db.draft = p;
                        }
                        setState(() => step++);
                      },
              ),
            ),
          ] else if (step == 2) ...[
            head('Who lives with you?'),
            Text(
              db.cloud
                  ? 'Once your home is ready, copy its private invite code from Profile. Each person can join with that code.'
                  : 'Add local housemates from Profile after creating your home.',
            ),
            gap,
            TextField(
              controller: address,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Housemate’s email',
                hintText: 'name@example.com',
              ),
              onSubmitted: (_) => addEmail(),
            ),
            gap,
            btn('Add invite draft', addEmail, color: sky),
            gap,
            for (final email in invites)
              InputChip(
                label: Text(email),
                onDeleted: () => setState(() => invites.remove(email)),
              ),
            txt(
              'Drafts stay on your device. No email will be sent automatically.',
              12,
              ink,
              false,
            ),
            gap,
            btn(
              invites.isEmpty ? 'Skip for now' : 'Review',
              () => setState(() => step++),
            ),
          ] else if (step == 3) ...[
            head('Your home is ready'),
            if (step == 1) ...[
              OutlinedButton(
                onPressed: () async {
                  final p = await editProfile(context, db.draft);
                  if (p != null && mounted) setState(() => db.draft = p);
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 54),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: BorderSide(color: ink.withAlpha(40)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  spacing: 9,
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: sky,
                      child: valid
                          ? txt(
                              (db.draft['name'] as String).characters.first
                                  .toUpperCase(),
                              14,
                            )
                          : const Icon(
                              Icons.person_outline,
                              color: ink,
                              size: 18,
                            ),
                    ),
                    Expanded(
                      child: txt(
                        valid ? db.draft['name'] : 'Set up your profile',
                        13,
                      ),
                    ),
                    const Icon(Icons.edit_outlined, size: 15),
                    txt('Edit profile', 13),
                  ],
                ),
              ),
              const SizedBox(height: 9),
            ],
            panel([
              txt(title, 20),
              Text(db.draft['name']),
              txt('Invite drafts  •  ${invites.length}', 13),
              for (final email in invites) Text(email),
            ], color: sky),
            btn('Go to my home', () => start()),
          ] else ...[
            if (!db.cloud) ...[
              head('Join the demo house'),
              const Text(
                'Try the existing Maple House with the sample code MAPLE-24.',
              ),
              gap,
              txt('Household code', 13),
              TextField(
                autocorrect: false,
                decoration: const InputDecoration(
                  hintText: 'MAPLE-24',
                  filled: false,
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() {
                  error = '';
                  code = v.trim().toUpperCase();
                }),
              ),
              gap,
              SizedBox(
                width: double.infinity,
                child: btn('Open demo house', () {
                  if (code != 'MAPLE-24') {
                    setState(
                      () => error = 'Enter MAPLE-24 to open the demo house.',
                    );
                    return;
                  }
                  if (!valid) db.draft = starter('Alex Morgan', 0);
                  start(demo: true);
                }, icon: Icons.arrow_forward),
              ),
            ] else ...[
              head('Join a household'),
              TextField(
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Private invite code',
                ),
                onChanged: (v) => setState(() => code = v.trim().toUpperCase()),
              ),
              gap,
              btn(
                'Join home',
                RegExp(r'^[A-Z2-9]{18}$').hasMatch(code)
                    ? () => start(join: true)
                    : null,
              ),
            ],
          ],
        ]),
        if (error != '') txt(error, 14, rose),
      ],
    );
  }
}

class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 350,
        height: 278,
        child: Stack(
          children: [
            Positioned(
              left: 30,
              top: -17,
              child: Image.asset(
                'assets/logo.png',
                height: 315,
                width: 320,
                fit: BoxFit.contain,
              ),
            ),
            for (final (x, y, c, icon, angle) in [
              (10.0, 49.0, leaf, Icons.check, -.23),
              (290.0, 39.0, sky, Icons.calendar_today_outlined, .2),
              (23.0, 185.0, rose, Icons.favorite_border, -.21),
              (287.0, 172.0, sun, Icons.chat_bubble_outline, .2),
            ])
              Positioned(
                left: x,
                top: y,
                child: Transform.rotate(
                  angle: angle,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: ink.withAlpha(32),
                          blurRadius: 6,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      color: c == rose ? Colors.white : ink,
                      size: 20,
                    ),
                  ),
                ),
              ),
            for (final (x, y, c) in [
              (20.0, 135.0, rose),
              (48.0, 160.0, sky),
              (302.0, 135.0, leaf),
              (316.0, 110.0, rose),
              (65.0, 57.0, sky),
            ])
              Positioned(
                left: x,
                top: y,
                child: Icon(Icons.auto_awesome, size: 9, color: c),
              ),
          ],
        ),
      ),
    ),
  );
}
