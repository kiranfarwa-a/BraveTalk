import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ai_gateway.dart';
import '../data/firebase_config.dart';
import '../data/viva_repository.dart';
import '../domain/viva.dart';
import 'agent.dart';

/// App state. Practice data goes through the repository (SQLite on the phone).
class Store extends ChangeNotifier {
  Store(this.prefs, this.repository, {this.firebaseReady = false});
  final SharedPreferences prefs;
  final VivaRepository repository;
  final bool firebaseReady;
  List<Viva> _vivas = [];

  String get apiKey => prefs.getString('key') ?? '';
  bool get aiReady => firebaseReady || apiKey.isNotEmpty;
  List<Viva> get vivas => List.of(_vivas);

  Agent agent(String language) => Agent(firebaseReady ? FirebaseGateway(firebaseModels) : GeminiGateway(apiKey), language: language);

  Future<void> load() async {
    // Move practices saved by the previous version into SQLite.
    for (final raw in prefs.getStringList('vivas') ?? <String>[]) {
      await repository.save(Viva.fromJson(jsonDecode(raw)));
    }
    await prefs.remove('vivas');
    await _refresh();
  }

  Future<void> _refresh() async {
    _vivas = await repository.all();
    notifyListeners();
  }

  Future<void> saveViva(Viva viva) async {
    await repository.save(viva);
    await _refresh();
  }

  Future<void> deleteViva(String id) async {
    await repository.delete(id);
    await _refresh();
  }

  Future<void> saveKey(String value) async {
    await prefs.setString('key', value);
    notifyListeners();
  }
}
