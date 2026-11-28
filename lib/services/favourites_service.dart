import '../core/local_storage.dart';
import 'auth_service.dart';

/// The logged-in user's favourite anime IDs, saved with shared_preferences.
///
/// We save the ID, not the name: the ID never changes and is unique, it is
/// what the API filters by (`filter[id]=1,5,11`), while titles can change,
/// repeat, or contain characters that are awkward to store.
class FavouritesService {
  FavouritesService._();

  /// Each user has their own key, so each account has its own list.
  static String? get _key {
    final user = AuthService.currentUser;
    return user == null ? null : 'favourites_$user';
  }

  static List<String> getIds() {
    final key = _key;
    if (key == null) return [];
    return LocalStorage.prefs.getStringList(key) ?? [];
  }

  static bool isFavourite(String id) => getIds().contains(id);

  /// Adds or removes [id]. Returns true if it is now a favourite.
  static Future<bool> toggle(String id) async {
    final key = _key;
    if (key == null) return false;
    final ids = getIds();
    final nowFavourite = !ids.contains(id);
    if (nowFavourite) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await LocalStorage.prefs.setStringList(key, ids);
    return nowFavourite;
  }
}
