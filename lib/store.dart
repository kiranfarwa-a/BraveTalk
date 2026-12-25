import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'viva.dart';

/// All data saved on the phone.
class Store extends ChangeNotifier {
  Store(this.prefs);
  final SharedPreferences prefs;

  String get apiKey => prefs.getString('key') ?? '';

  List<Viva> get vivas => [for (final raw in prefs.getStringList('vivas') ?? <String>[]) Viva.fromJson(jsonDecode(raw))];

  Future<void> _write(List<Viva> all) async {
    await prefs.setStringList('vivas', [for (final v in all) jsonEncode(v.toJson())]);
    notifyListeners();
  }

  Future<void> saveViva(Viva viva) {
    final all = vivas;
    final i = all.indexWhere((v) => v.id == viva.id);
    i < 0 ? all.add(viva) : all[i] = viva;
    return _write(all);
  }

  Future<void> deleteViva(String id) => _write(vivas..removeWhere((v) => v.id == id));

  Future<void> saveKey(String value) async {
    await prefs.setString('key', value);
    notifyListeners();
  }
}
