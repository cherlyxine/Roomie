import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../services/sound.dart';

class NoiseSensorPoc extends StatefulWidget {
  const NoiseSensorPoc({super.key});
  @override
  State<NoiseSensorPoc> createState() => _NoiseSensorPocState();
}

class _NoiseSensorPocState extends State<NoiseSensorPoc>
    with WidgetsBindingObserver {
  final meter = NoiseMeter();
  Completer<void>? session;
  String status = 'Ready • Microphone off';
  bool live = false, failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Permission prompts may briefly make the app inactive.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        (live && state == AppLifecycleState.inactive)) {
      stop('Stopped • App left foreground');
    }
  }

  void stop(String message, {bool error = false}) {
    final done = session;
    if (done == null || done.isCompleted) return;
    status = message;
    failed = error;
    live = false;
    meter.clearStreak();
    done.complete();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final done = session;
    if (done != null && !done.isCompleted) done.complete();
    super.dispose();
  }

  Future<void> start() async {
    if (!kDebugMode || session != null) return;
    final done = Completer<void>();
    session = done;
    AudioRecorder? recorder;
    StreamSubscription<Uint8List>? subscription;
    bool started = false;
    setState(() {
      meter.reset();
      failed = false;
      status = 'Checking microphone permission…';
    });
    try {
      recorder = AudioRecorder();
      final allowed = await recorder.hasPermission();
      if (done.isCompleted) return;
      if (!allowed) {
        stop(
          'Permission denied. Allow microphone access in Settings and try again.',
          error: true,
        );
        return;
      }
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        stop('Return to the app and press Start again.');
        return;
      }
      final pcm = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: NoiseMeter.rate,
          numChannels: 1,
        ),
      );
      started = true;
      if (done.isCompleted) return;
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        stop('Stopped • App left foreground');
        return;
      }
      setState(() {
        live = true;
        status = 'Listening • Waiting for samples';
      });
      subscription = pcm.listen(
        (bytes) {
          if (done.isCompleted || bytes.isEmpty) return;
          if (meter.add(bytes)) {
            setState(() {
              status = 'Listening';
            });
          }
        },
        onError: (Object error) => stop(
          'Microphone stream failed. Check the input device.',
          error: true,
        ),
        onDone: () =>
            stop('Microphone stream ended. Press Start to retry.', error: true),
        cancelOnError: true,
      );
      await done.future;
    } catch (_) {
      stop(
        'Microphone unavailable. Check permission and close other audio apps.',
        error: true,
      );
    } finally {
      bool releaseError = false;
      try {
        await subscription?.cancel();
      } catch (_) {
        releaseError = true;
      }
      try {
        if (started) await recorder?.stop();
      } catch (_) {
        releaseError = true;
      }
      try {
        await recorder?.dispose();
      } catch (_) {
        releaseError = true;
      }
      meter.clearStreak();
      session = null;
      live = false;
      if (releaseError) {
        failed = true;
        status = 'Microphone cleanup failed. Close the app before retrying.';
      }
      if (mounted) setState(() {});
    }
  }

  String reading(double? value) =>
      value == null ? '—' : '${value.toStringAsFixed(1)} dBFS';

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    final warning = live && meter.alert;
    final busy = session != null;
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) stop('Stopped');
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Microphone PoC')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'DEVELOPER ONLY   /   PCM16 • 16 kHz • Mono',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              const Text('Live level'),
              Text(
                reading(live ? meter.level : null),
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: live ? ((meter.level ?? -96) + 96) / 96 : 0,
                minHeight: 10,
                color: warning ? colors.error : null,
              ),
              const SizedBox(height: 12),
              Text('Peak   ${reading(meter.peak)}'),
              const SizedBox(height: 24),
              Text(
                'Threshold   ${meter.limit.round()} dBFS',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Slider(
                min: -75,
                max: -5,
                divisions: 70,
                value: meter.limit,
                onChanged: (v) => setState(() => meter.setLimit(v)),
              ),
              const Text(
                'Alert after 1 continuous second above the threshold.',
              ),
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: warning || failed
                        ? colors.errorContainer
                        : colors.surfaceContainerHighest,
                  ),
                  child: Text(
                    warning ? 'Above threshold for at least 1 second' : status,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: warning || failed
                          ? colors.onErrorContainer
                          : colors.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy
                    ? (session!.isCompleted
                          ? null
                          : () => stop('Stopped • Microphone off'))
                    : start,
                icon: Icon(busy ? Icons.stop : Icons.mic_none),
                label: Text(busy ? 'Stop' : 'Start'),
              ),
              const SizedBox(height: 18),
              const Text(
                'Audio is processed in memory only. Nothing is saved or uploaded. Leaving this screen stops the microphone.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
