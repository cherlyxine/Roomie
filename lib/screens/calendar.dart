import '../widgets/ui.dart';

class Calendar extends StatefulWidget {
  const Calendar({super.key});
  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  DateTime day = midnight(DateTime.now());
  bool filter = false;
  void add() {
    String name = '';
    TimeOfDay when = const TimeOfDay(hour: 18, minute: 0);
    DateTime selected = day;
    sheet<void>(
      context,
      'New shared event',
      (b, set) => [
        TextField(
          decoration: const InputDecoration(hintText: 'What’s happening?'),
          onChanged: (v) => set(() => name = v.trim()),
        ),
        ListTile(
          title: Text(dateKey(selected)),
          leading: const Icon(Icons.calendar_today),
          onTap: () async {
            final v = await showDatePicker(
              context: b,
              initialDate: selected,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (v != null && b.mounted) set(() => selected = v);
          },
        ),
        ListTile(
          title: Text(when.format(b)),
          leading: const Icon(Icons.schedule),
          onTap: () async {
            final v = await showTimePicker(context: b, initialTime: when);
            if (v != null && b.mounted) set(() => when = v);
          },
        ),
        btn(
          'Add to calendar',
          name == ''
              ? null
              : () {
                  db.put(keygen(), {
                    'name': name,
                    'kind': 'event',
                    'day': dateKey(selected),
                    'time': clock(when.hour * 60 + when.minute),
                    'who': db.uid,
                  });
                  setState(() {
                    day = selected;
                    filter = true;
                  });
                  Navigator.pop(b);
                },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final events = db.all('event')
      ..sort(
        (a, b) =>
            ('${a["day"]}${a["time"]}').compareTo('${b["day"]}${b["time"]}'),
      );
    final matches = events.where(
      (e) => filter
          ? e['day'] == dateKey(day)
          : e['day'].compareTo(dateKey(DateTime.now())) >= 0,
    );
    final first = DateTime(day.year, day.month);
    final days = DateTime(day.year, day.month + 1, 0).day;
    return page('Our calendar', [
      panel(
        [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() {
                  day = DateTime(day.year, day.month - 1);
                  filter = true;
                }),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: txt(
                    MaterialLocalizations.of(context).formatMonthYear(day),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() {
                  day = DateTime(day.year, day.month + 1);
                  filter = true;
                }),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
        color: sky,
        pad: 2,
      ),
      Row(
        children: [
          for (final s in 'MTWTFSS'.split(''))
            Expanded(child: Center(child: txt(s, 13))),
        ],
      ),
      gap,
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 7,
        children: [
          for (int i = 1; i < first.weekday; i++) const SizedBox(),
          for (int n = 1; n <= days; n++)
            Builder(
              builder: (c) {
                final d = DateTime(day.year, day.month, n);
                return InkWell(
                  onTap: () => setState(() {
                    day = d;
                    filter = true;
                  }),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: n == day.day ? sun : Colors.white,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        txt('$n', 13),
                        if (events.any((e) => e['day'] == dateKey(d)))
                          const CircleAvatar(radius: 3, backgroundColor: rose),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      gap,
      head(
        filter ? dateKey(day) : 'Coming up',
        filter
            ? TextButton(
                onPressed: () => setState(() => filter = false),
                child: const Text('All upcoming'),
              )
            : null,
      ),
      if (matches.isEmpty) const Text('No events. Tap + to add one.'),
      for (final e in matches)
        panel([
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: face(e['who']),
            title: Text(e['name']),
            subtitle: Text('${e["day"]}  •  ${e["time"]}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(context, 'Delete this event?')) {
                  db.remove(e['id']);
                }
              },
            ),
          ),
        ], pad: 8),
    ], action: plus(add));
  }
}
