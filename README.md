# MyAnime

A Flutter anime app built on the real [Kitsu API](https://kitsu.docs.apiary.io/).
It started as the section 7 base app and now handles everything a real API can
do to it: null data, error responses, pagination, no internet. It also has
accounts, search and favourites.

Packages: `dio`, `go_router`, `shared_preferences` (no state management package).

## Screenshots

| Login | Home | Upcoming (fallbacks) |
|---|---|---|
| ![Login](docs/screenshots/login.png) | ![Home](docs/screenshots/home.png) | ![Upcoming](docs/screenshots/upcoming.png) |

| Search, no results | Favourites | No internet |
|---|---|---|
| ![No results](docs/screenshots/search_empty.png) | ![Favourites](docs/screenshots/favourites.png) | ![Offline](docs/screenshots/offline.png) |

Screen recording: [docs/demo.mp4](docs/demo.mp4) (no internet + Retry, upcoming fallbacks, empty search, two accounts with different favourites).

## Project structure

```
lib/
├── main.dart                     loads shared_preferences, starts the app
├── router.dart                   GoRouter + login redirect
├── core/
│   ├── api_client.dart           the ONE Dio client (baseUrl, timeouts, headers)
│   ├── api_exception.dart        DioException → clear message (errors[0].detail)
│   └── local_storage.dart        the SharedPreferences instance
├── models/
│   ├── anime.dart                null-safe Anime.fromJson + UI fallbacks
│   └── anime_page.dart           one page: items, meta.count, links.next
├── services/
│   ├── anime_service.dart        list/search/filter + filter[id] requests
│   ├── auth_service.dart         sign up / log in / log out
│   └── favourites_service.dart   favourite IDs per user
├── pages/
│   ├── login_page.dart
│   ├── home_page.dart
│   └── fav_page.dart
└── widgets/
    ├── anime_card.dart
    ├── app_drawer.dart
    └── message_view.dart         error / empty state with optional Retry
```

## What was done

### Part A: networking

- **A1 Null-safe model.** `Anime.fromJson` reads every field with a safe helper.
  `averageRating` stays a `String?` (Kitsu sends `"82.13"`), `episodeCount` is an
  `int?`. The UI shows **N/A** for a missing rating, a **No image** placeholder for
  a missing poster (or a poster that fails to load), and **No description** for an
  empty description. `AnimePage.fromJson` skips a broken item instead of failing the
  whole page. The **Upcoming** chip on Home loads `filter[status]=upcoming`.
- **A2 Errors.** If the body has an `errors` array, the app shows `errors[0].detail`
  (for example `page[limit]=25` → *Limit exceeds maximum page size of 20.*).
  400 and 406 also have their own fallback messages.
- **A3 One client.** `ApiClient.dio` holds the base URL, timeouts and headers. No
  request sets its own.
- **A4 Sparse fields.** Every list request sends
  `fields[anime]=canonicalTitle,slug,description,averageRating,episodeCount,posterImage`,
  and cards show `canonicalTitle`.
- **A5 Pagination.** 20 per page. A `_loadingNextPage` flag blocks double requests.
  Loading stops when `links.next` is missing. A small spinner shows at the bottom
  while the next page loads. If page 2+ fails, a SnackBar shows the error and the
  next scroll retries. Pull to refresh reloads from page 1. A "generation" counter
  ignores old responses when the search or filter changes mid-request.

### Part B: features

- **B1 Accounts.** One Login page with validation (username not empty, password ≥ 6),
  "Log in" and "Sign up" buttons, and the messages *Wrong username or password*,
  *Username already exists* and *Account created*. Many accounts can exist. GoRouter's
  `redirect` sends a logged-in user straight to Home, and a logged-out user to Login.
  Log out is in the Drawer.
  > ⚠️ Passwords are stored in plain text in shared_preferences. This is only practice.
  > Real apps use a server, JWT and secure storage.
- **B2 Search.** `filter[text]` with a 500 ms debounce. Search is paginated, so you
  get all results, not just the first one. `meta.count == 0` shows
  *No results for "..."*. Clearing the field brings back the full list.
- **B3 Favourites.** Each card has a heart (filled = favourite). IDs are stored per
  user (`favourites_<username>`). Favourites loads them all in one request,
  `GET /anime?filter[id]=1,5,11`. Empty state: *No favourites yet*. Removing one
  takes it off the list at once. A Drawer moves between Home and Favourites.

  **Why the ID and not the name?** The ID is unique and never changes. It is also what
  the API can filter by (`filter[id]`). Titles can change (translations,
  re-titles), two anime can share a name, and the API can't fetch a list by title.

## A6: The release build

```
flutter build apk --release
```

**What was missing:** the `INTERNET` permission in
`android/app/src/main/AndroidManifest.xml`. Without it, the release APK can't open
any network connection, so every request fails with a connection error.

**Why debug worked anyway:** Flutter adds `<uses-permission android:name="android.permission.INTERNET"/>`
to `android/app/src/debug/AndroidManifest.xml` and `src/profile/AndroidManifest.xml`.
The Flutter tool needs it to talk to the running app (hot reload, breakpoints,
DevTools). Android merges the `debug` manifest into debug builds only, so the
debug app gets internet "for free". The release build only uses the `main`
manifest, which didn't have the permission. The fix is adding it to the main
manifest.

## Part C: Spot the problem

Home prints `Home: initState` / `Home: dispose`, and Favourites prints
`Favourites: initState` / `Favourites: dispose`. Home and Favourites are plain
`GoRoute`s (no ShellRoute). The Drawer uses `context.go`. The heart button in
Home's AppBar uses `context.push('/fav')`.

**1. Test 1 (`go`): why was the heart updated?**
`context.go('/fav')` replaces the whole stack, so Home is removed and the console
shows `Home: dispose`. `context.go('/home')` then builds a brand new Home, and the
console prints `Home: initState` again. The new `initState` reads the favourite IDs
from shared_preferences again, so the heart shows the real, updated value.
It was correct only because Home was rebuilt from scratch, not because Home was told
about the change.

**2. Test 2 (`push`/`pop`): why is the heart still filled?**
`context.push('/fav')` puts Favourites on top of Home. Home stays alive underneath
with its old `State`. `pop()` just shows that same Home again. `initState` does
not run, so the console shows **no** new `Home: initState` (only
`Favourites: initState` and then `Favourites: dispose`). Home's `_favouriteIds` set
is still the copy it read before we left, so the heart stays filled.

**3. Which screen is right?**
Favourites (and shared_preferences behind it) has the correct favourites: it
removed the ID from storage and from its own list. Home shows an old copy. It
copied the IDs into its own `Set` in `initState` and has no way to know they changed.

**4. A fix with what we know.**
In Home: `await context.push('/fav'); if (!mounted) return; setState(() => _favouriteIds = FavouritesService.getIds().toSet());`
(see `_openFavouritesWithPush` in `home_page.dart`; set `reloadFavouritesAfterPush = false`
to see the bug again). Other options: pass an `onChanged` callback to FavPage, or
return a result from `pop`. What's ugly: Home has to know that Favourites *might*
change something and reload "just in case", even when nothing changed. Every way of
opening Favourites (AppBar, Drawer, deep link) needs the same code, and forgetting
it in one place brings the bug back. The data now lives in two places (storage +
Home's `Set`) that we keep in sync by hand.

**5. With 10 screens?**
No. Each screen keeps its own copy, so every screen that changes favourites would
need to reload, call back or pass results to every other screen showing them. Screens
that are alive at the same time but not in a push/pop relationship (tabs, a
ShellRoute, a side panel) have no `await push` to hook into. The callbacks would
have to be passed down through many constructors, and the number of connections
grows with every screen. What we need is **one source of truth** that holds the
favourites and *notifies* every screen listening to it when they change (for
example `ChangeNotifier` + `ListenableBuilder`, or a state-management package).
That is the point of the next part of the course.

## Run it

```
flutter pub get
flutter run
flutter analyze
flutter test
```

`kitsu.http` has every request the app sends. Try them with the VS Code REST Client
before changing the Dart code.
