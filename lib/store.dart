import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mission.dart';

class Session {
  Session(this.goal, this.score, this.date);
  final String goal, date;
  final int score;
}

/// All data saved on the phone.
class Store extends ChangeNotifier {
  Store(this.prefs);
  final SharedPreferences prefs;

  String get apiKey => prefs.getString('key') ?? '';
  String get person => prefs.getString('person') ?? '';
  String get language => prefs.getString('language') ?? 'en-US';
  List<String> get memory => prefs.getStringList('memory') ?? [];

  List<Session> get sessions => [
        for (final raw in prefs.getStringList('sessions') ?? <String>[])
          if (jsonDecode(raw) case {'goal': final String g, 'score': final int s, 'date': final String d}) Session(g, s, d)
      ];

  int get best => sessions.fold(0, (b, s) => s.score > b ? s.score : b);
  double get average => sessions.isEmpty ? 0 : sessions.fold(0, (t, s) => t + s.score) / sessions.length;

  List<Mission> get missions =>
      [for (final raw in prefs.getStringList('missions') ?? <String>[]) Mission.fromJson(jsonDecode(raw))];

  Future<void> saveMission(Mission mission) async {
    final all = missions;
    final i = all.indexWhere((m) => m.id == mission.id);
    i < 0 ? all.add(mission) : all[i] = mission;
    await prefs.setStringList('missions', [for (final m in all) jsonEncode(m.toJson())]);
    notifyListeners();
  }

  Future<void> saveMemory(List<String> items) async {
    await prefs.setStringList('memory', items);
    notifyListeners();
  }

  Future<void> save(String name, String value) async {
    await prefs.setString(name, value);
    notifyListeners();
  }

  Future<void> addSession(String goal, int score, List<String> newMemory) async {
    final now = DateTime.now();
    final all = [
      ...?prefs.getStringList('sessions'),
      jsonEncode({'goal': goal, 'score': score, 'date': '${now.day}/${now.month}/${now.year}'}),
    ];
    await prefs.setStringList('sessions', all.length > 20 ? all.sublist(all.length - 20) : all);
    await prefs.setStringList('memory', newMemory);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await prefs.remove('sessions');
    await prefs.remove('memory');
    await prefs.remove('missions');
    notifyListeners();
  }
}
