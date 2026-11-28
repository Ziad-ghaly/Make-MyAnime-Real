import 'package:shared_preferences/shared_preferences.dart';

/// Holds the one SharedPreferences instance, loaded once in main().
/// Loading it before runApp lets the router know synchronously
/// whether someone is logged in.
class LocalStorage {
  LocalStorage._();

  static late final SharedPreferences prefs;

  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
  }
}
