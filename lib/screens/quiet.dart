import 'package:flutter/foundation.dart' show kDebugMode;
import 'noise_sensor_poc.dart';
import 'dart:async';
import 'package:record/record.dart';
import '../services/sound.dart';
import '../widgets/ui.dart';

class Quiet extends StatefulWidget {
  const Quiet({super.key});
  @override
  State<Quiet> createState() => _QuietState();
}

class _QuietState extends State<Quiet> with WidgetsBindingObserver {
  final mic = AudioRecorder();
  StreamSubscription? stream;
  Timer? timer;
  double? level, peak;
  bool active = false, monitor = false, busy = false;
  int left = 0, streak = 0;
  DateTime last = DateTime(2000);
  String status = 'Ready to test';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    stream?.cancel();
    mic.dispose();
    super.dispose();
  }

  Future<void> stop([String? msg]) async {
    if (!active) return;
    timer?.cancel();
    active = false;
    await stream?.cancel();
    await mic.stop();
    if (mounted) {
      setState(
        () => status =
            msg ??
            (peak == null
                ? 'No reading'
                : 'Peak ${peak!.round()} dBFS • ${peak! > db.home["limit"] ? "Above limit" : "Within limit"}'),
      );
    }
  }

  Future<void> start(bool continuous) async {
    setState(() {
      busy = true;
      status = 'Checking microphone…';
    });
    try {
      if (!await mic.hasPermission()) {
        status = 'Allow microphone access in Settings to use this feature.';
        return;
      }
      if (!mounted) return;
      final pcm = await mic.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          numChannels: 1,
          sampleRate: 16000,
        ),
      );
      if (!mounted) {
        await mic.stop();
        return;
      }
      active = true;
      monitor = continuous;
      level = peak = null;
      left = 10;
      streak = 0;
      status = 'Listening';
      stream = pcm.listen(
        (bytes) {
          if (!mounted || !active || bytes.isEmpty) return;
          final v = dbfs(bytes);
          final now = DateTime.now();
          if (peak == null || v > peak!) peak = v;
          final high = v > db.home['limit'];
          final quiet = inQuiet(
            now.hour * 60 + now.minute,
            db.home['start'],
            db.home['end'],
          );
          streak = high ? streak + bytes.length : 0;
          if (streak >= 32000 &&
              (!continuous || quiet) &&
              now.difference(last).inSeconds > 10) {
            last = now;
            tell('Above the house limit. Let’s keep things quiet.');
          }
          setState(() {
            level = v;
            status = continuous && !quiet
                ? 'Outside quiet hours'
                : high
                ? 'Above limit'
                : 'Within limit';
          });
        },
        onError: (_) => stop('Microphone unavailable'),
        onDone: () => stop(),
      );
      if (!continuous) {
        timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted) return;
          setState(() => left--);
          if (left == 0) stop();
        });
      }
    } catch (_) {
      status = 'Could not start the microphone. Check permission.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void settings(bool personal) {
    final row = personal ? db.me : db.home;
    int from = row['start'], to = row['end'], limit = db.home['limit'];
    sheet<void>(
      context,
      personal ? 'My preferences' : 'House quiet hours',
      (b, set) => [
        for (final first in [true, false])
          ListTile(
            title: Text(first ? 'Start' : 'End'),
            trailing: txt(clock(first ? from : to)),
            onTap: () async {
              final v = first ? from : to;
              final t = await showTimePicker(
                context: b,
                initialTime: TimeOfDay(hour: v ~/ 60, minute: v % 60),
              );
              if (b.mounted && t != null) {
                set(() {
                  if (first) {
                    from = t.hour * 60 + t.minute;
                  } else {
                    to = t.hour * 60 + t.minute;
                  }
                });
              }
            },
          ),
        if (!personal) ...[
          txt('Quiet-hours maximum  $limit dBFS'),
          Slider(
            value: limit.toDouble(),
            min: -75,
            max: -5,
            divisions: 70,
            onChanged: (v) => set(() => limit = v.round()),
          ),
        ],
        btn(
          'Save changes',
          from == to
              ? null
              : () {
                  db.put(personal ? db.uid : 'home', {
                    'start': from,
                    'end': to,
                    if (!personal) 'limit': limit,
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
      final h = db.home;
      return page('Quiet hours', [
        if (kDebugMode && const bool.fromEnvironment('SHOW_NOISE_POC'))
          TextButton.icon(
            onPressed: active || busy
                ? null
                : () => push(c, const NoiseSensorPoc()),
            icon: const Icon(Icons.science_outlined),
            label: const Text('Microphone PoC'),
          ),
        panel([
          const Center(
            child: CircleAvatar(
              radius: 25,
              backgroundColor: Colors.white,
              child: Icon(Icons.dark_mode_outlined),
            ),
          ),
          gap,
          Center(child: txt('${clock(h["start"])} – ${clock(h["end"])}', 25)),
          gap,
          Center(
            child: btn(
              'Maximum ${h["limit"]} dBFS  •  Edit',
              () => settings(false),
              color: Colors.white,
            ),
          ),
        ], color: sky),
        head('Everyone’s preferences'),
        for (final p in db.people)
          ListTile(
            leading: face(p['id']),
            title: Text(p['name']),
            subtitle: Text('${clock(p["start"])} – ${clock(p["end"])}'),
            trailing: p['id'] == db.uid
                ? IconButton(
                    onPressed: () => settings(true),
                    icon: const Icon(Icons.edit),
                  )
                : null,
          ),
        head('Noise check'),
        panel([
          txt('Test your quiet-hours limit', 18),
          gap,
          const Text(
            'Sound is processed on this phone only. No audio is saved or uploaded. dBFS is relative to this microphone, not calibrated room loudness.',
          ),
          gap,
          LinearProgressIndicator(
            minHeight: 12,
            borderRadius: BorderRadius.circular(9),
            color: (level ?? -96) > h['limit'] ? rose : leaf,
            value: ((level ?? -96) + 96) / 96,
          ),
          gap,
          txt(level == null ? 'No reading yet' : '${level!.round()} dBFS', 23),
          Text(status),
          gap,
          if (active)
            btn(
              monitor ? 'Stop monitoring' : 'Stop check • $left s',
              () => stop(),
              color: rose,
            )
          else ...[
            btn(
              'Start 10-second check',
              busy ? null : () => start(false),
              icon: Icons.mic_none,
            ),
            gap,
            btn(
              'Monitor quiet hours',
              busy ? null : () => start(true),
              color: sky,
            ),
          ],
          gap,
          txt(
            'Monitoring only runs while this screen is open. It alerts you here after a second above the limit during quiet hours.',
            13,
            ink,
            false,
          ),
        ]),
      ]);
    },
  );
}
