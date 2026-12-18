import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../firebase_options.dart';

typedef Data = Map<String, dynamic>;
final db = House();
final messenger = GlobalKey<ScaffoldMessengerState>();
void tell(String message) {
  messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}

String keygen() => List.generate(
  18,
  (_) => 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'[Random.secure().nextInt(32)],
).join();
String dateKey(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime midnight(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime shift(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);
DateTime monday(DateTime d) => shift(d, 1 - d.weekday);
bool inQuiet(int now, int start, int end) =>
    start < end ? now >= start && now < end : now >= start || now < end;
int share(int cents, int count, int index) =>
    cents ~/ count + (index < cents % count ? 1 : 0);
const rooms = ['Living room', 'Bathroom', 'Kitchen', 'Bins & recycling'];
const chores = [
  ['Vacuum the floor', 'Tidy the sofa', 'Dust shared surfaces'],
  [
    'Replace the bath mat and towels',
    'Clean the toilet',
    'Wipe the mirror and sink',
  ],
  ['Empty dishwasher', 'Wipe counters and stovetop', 'Clean the sink'],
  ['Take out the trash', 'Sort recycling', 'Replace bin liners'],
];
Data starter(String name, int i) => {
  'kind': 'person',
  'name': name,
  'skin': i % 5,
  'hair': i % 5,
  'outfit': i % 5,
  'long': i.isOdd,
  'bio': '',
  'start': 1320,
  'end': 420,
};

class House extends ChangeNotifier {
  late SharedPreferences prefs;
  bool cloud = false, ready = false;
  String id = '', uid = 'me';
  String? failure;
  Data draft = starter('', 3);
  final Map<String, Data> rows = {};
  StreamSubscription<QuerySnapshot<Data>>? sub;
  CollectionReference<Data> get entries => FirebaseFirestore.instance
      .collection('houses')
      .doc(id)
      .collection('entries');
  DocumentReference<Data> get account =>
      FirebaseFirestore.instance.collection('accounts').doc(uid);
  List<Data> all(String kind) =>
      rows.values.where((r) => r['kind'] == kind).toList()..sort(
        (a, b) =>
            (a['created'] as int? ?? 0).compareTo(b['created'] as int? ?? 0),
      );
  List<Data> get people => all('person');
  Data get me => rows[uid] ?? draft;
  Data get home => rows['home'] ?? {};
  String name(dynamic k) => rows[k]?['name'] ?? 'Unassigned';
  String get slot => cloud ? 'cloud' : 'local';
  bool get tour => prefs.getBool('tour-$id') ?? true;
  bool get alerts => prefs.getBool('alerts-$id') ?? true;
  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    cloud = prefs.getBool('cloud') ?? false;
    await load();
  }

  Future<void> load() async {
    failure = null;
    try {
      if (cloud) {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }
        final auth = FirebaseAuth.instance;
        uid = (auth.currentUser ?? (await auth.signInAnonymously()).user!).uid;
        id =
            (await account.get().timeout(
              const Duration(seconds: 12),
            )).data()?['home'] ??
            '';
        if (id.isNotEmpty) {
          await watch();
        }
      } else {
        uid = 'me';
        id = prefs.getString('localId') ?? '';
        final map = jsonDecode(prefs.getString('rows') ?? '{}') as Map;
        for (final k in map.keys) {
          rows[k] = Data.from(map[k]);
        }
        ready = rows.containsKey('home');
      }
    } catch (e) {
      failure = 'Could not connect. Check Firebase setup and internet. $e';
    }
    notifyListeners();
  }

  Future<void> mode(bool value) async {
    await sub?.cancel();
    rows.clear();
    ready = false;
    id = '';
    cloud = value;
    await prefs.setBool('cloud', value);
    await load();
  }

  Future<void> watch() async {
    await sub?.cancel();
    final first = Completer<void>();
    sub = entries.snapshots().listen(
      (s) {
        rows.clear();
        for (final doc in s.docs) {
          rows[doc.id] = {...doc.data(), 'id': doc.id};
        }
        ready = rows.containsKey('home') && rows.containsKey(uid);
        if (!first.isCompleted) first.complete();
        notifyListeners();
      },
      onError: (Object e) {
        if (!first.isCompleted) {
          first.completeError(e);
        } else {
          tell('Sync failed. Check your connection.');
        }
      },
    );
    await first.future.timeout(const Duration(seconds: 15));
  }

  Future<void> saveLocal() async {
    await prefs.setString('rows', jsonEncode(rows));
    await prefs.setString('localId', id);
  }

  Future<void> enter(
    String title, {
    String? code,
    bool demo = false,
    List<String> invites = const [],
  }) async {
    id = code ?? keygen();
    if (invites.isNotEmpty) await prefs.setStringList('drafts-$id', invites);
    final seed = <String, Data>{};
    void add(String k, Data data) {
      seed[k] = {
        ...data,
        'created': DateTime.now().microsecondsSinceEpoch,
        'id': k,
      };
    }

    if (code == null) {
      add('home', {
        'kind': 'settings',
        'name': title,
        'start': 1320,
        'end': 420,
        'limit': -35,
      });
      if (demo) {
        for (int i = 0; i < 3; i++) {
          add('m$i', starter(['Maya', 'Jonah', 'Noah'][i], i + 1));
        }
      }
      for (int i = 0; i < rooms.length; i++) {
        add('r$i', {'kind': 'room', 'name': rooms[i]});
        for (int j = 0; j < 3; j++) {
          add('t$i$j', {
            'kind': 'task',
            'room': 'r$i',
            'name': chores[i][j],
            'who': i == 2 && j == 0
                ? uid
                : demo
                ? 'm$j'
                : '',
          });
        }
      }
      if (demo) {
        for (final n in ['Milk', 'Eggs', 'Bread', 'Dish soap', 'Bananas']) {
          add(keygen(), {'kind': 'item', 'name': n, 'who': uid, 'done': false});
        }
        add(keygen(), {
          'kind': 'topic',
          'name': 'Can we keep calls quieter after 10?',
          'detail': 'Could we use headphones in shared spaces?',
          'who': 'm0',
          'v_m0': 1,
        });
        add(keygen(), {
          'kind': 'event',
          'name': 'Movie night',
          'day': dateKey(shift(DateTime.now(), 2)),
          'time': '20:00',
          'who': 'm1',
        });
      }
    }
    add(uid, draft);
    if (cloud) {
      if (code != null) {
        final h = await entries.doc('home').get();
        if (!h.exists) throw Exception('Invalid code');
      }
      final batch = FirebaseFirestore.instance.batch();
      for (final e in seed.entries) {
        batch.set(entries.doc(e.key), e.value);
      }
      batch.set(account, {'home': id});
      await batch.commit();
      await watch();
    } else {
      rows
        ..clear()
        ..addAll(seed);
      await saveLocal();
      ready = true;
      notifyListeners();
    }
  }

  Future<bool> put(String k, Data data) async {
    final patch = {
      ...data,
      if (!rows.containsKey(k))
        'created': DateTime.now().microsecondsSinceEpoch,
      'id': k,
    };
    try {
      if (cloud) {
        await entries.doc(k).set(patch, SetOptions(merge: true));
      } else {
        rows[k] = {...?rows[k], ...patch};
        notifyListeners();
        await saveLocal();
      }
      return true;
    } catch (_) {
      tell('Could not save this change.');
      return false;
    }
  }

  Future<void> remove(String k) async {
    try {
      if (cloud) {
        await entries.doc(k).delete();
      } else {
        rows.remove(k);
        notifyListeners();
        await saveLocal();
      }
    } catch (_) {
      tell('Could not delete this item.');
    }
  }

  Future<void> leave() async {
    await prefs.remove('drafts-$id');
    if (cloud) {
      await account.delete();
      await sub?.cancel();
      await entries.doc(uid).delete();
    } else {
      await prefs.remove('localId');
      await prefs.remove('rows');
    }
    ready = false;
    id = '';
    rows.clear();
    notifyListeners();
  }
}

String week([DateTime? d]) => dateKey(monday(d ?? DateTime.now()));
String owner(Data t, [DateTime? d]) {
  final w = week(d);
  final v = db.rows[t['room']]?['owner_$w'];
  return v == null || v == '' ? t['who_$w'] ?? t['who'] ?? '' : v;
}

bool done(Data t, [DateTime? d]) => t['done_${week(d)}'] == true;
