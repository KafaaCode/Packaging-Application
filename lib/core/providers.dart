import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'network/api_client.dart';

final sharedPrefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError('overridden in main'));

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(onUnauthorized: () => ref.read(authProvider.notifier).forceLogout());
});

// ───────────── Theme ─────────────
class ThemeNotifier extends StateNotifier<ThemeMode> {
  ThemeNotifier(this._prefs)
      : super(switch (_prefs.getString('theme')) { 'dark' => ThemeMode.dark, 'light' => ThemeMode.light, _ => ThemeMode.system });
  final SharedPreferences _prefs;

  void setDark(bool dark) {
    state = dark ? ThemeMode.dark : ThemeMode.light;
    _prefs.setString('theme', dark ? 'dark' : 'light');
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) => ThemeNotifier(ref.read(sharedPrefsProvider)));

// ───────────── Auth ─────────────
class AuthState {
  const AuthState({this.user, this.initializing = true});
  final AppUser? user;
  final bool initializing;
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this.ref) : super(const AuthState()) {
    _restore();
  }
  final Ref ref;
  ApiClient get _api => ref.read(apiClientProvider);

  /// Restore the persisted session on start.
  Future<void> _restore() async {
    if (await _api.token == null) {
      state = const AuthState(initializing: false);
      return;
    }
    try {
      final data = await _api.call((d) => d.get('/me'));
      state = AuthState(user: AppUser.fromJson(data), initializing: false);
    } catch (_) {
      state = const AuthState(initializing: false);
    }
  }

  Future<void> login(String email, String password) async {
    final data = await _api.call((d) => d.post('/login', data: {'email': email, 'password': password}));
    await _startSession(data);
  }

  Future<void> register(Map<String, dynamic> body) async {
    final data = await _api.call((d) => d.post('/register', data: body));
    await _startSession(data);
  }

  Future<void> _startSession(dynamic data) async {
    await _api.saveToken(data['token']);
    state = AuthState(user: AppUser.fromJson(data['user']), initializing: false);
  }

  void setUser(AppUser u) => state = AuthState(user: u, initializing: false);

  Future<void> logout() async {
    try {
      await _api.call((d) => d.post('/logout'));
    } catch (_) {}
    await forceLogout();
  }

  Future<void> forceLogout() async {
    await _api.clearToken();
    state = const AuthState(initializing: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier(ref));

// ───────────── Settings ─────────────
final settingsProvider = FutureProvider<AppSettings>((ref) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/settings/public'));
  return AppSettings.fromJson(Map<String, dynamic>.from(d));
});

final categoriesProvider = FutureProvider.autoDispose<List<Category>>((ref) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/categories'));
  return (d as List).map((e) => Category.fromJson(Map<String, dynamic>.from(e))).toList();
});

// ───────────── Cart ─────────────
class CartNotifier extends StateNotifier<AsyncValue<Cart>> {
  CartNotifier(this.ref) : super(const AsyncValue.loading()) {
    load();
  }
  final Ref ref;
  ApiClient get _api => ref.read(apiClientProvider);

  Future<void> load() async {
    try {
      state = AsyncValue.data(Cart.fromJson(await _api.call((d) => d.get('/cart'))));
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  Future<void> add(int productId, int qty) async {
    final d = await _api.call((d) => d.post('/cart/items', data: {'product_id': productId, 'quantity': qty}));
    state = AsyncValue.data(Cart.fromJson(d));
  }

  Future<void> setQuantity(int itemId, int qty) async {
    final d = await _api.call((d) => d.patch('/cart/items/$itemId', data: {'quantity': qty}));
    state = AsyncValue.data(Cart.fromJson(d));
  }

  Future<void> remove(int itemId) async {
    final d = await _api.call((d) => d.delete('/cart/items/$itemId'));
    state = AsyncValue.data(Cart.fromJson(d));
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, AsyncValue<Cart>>((ref) {
  // Rebuild (and reload) whenever the signed-in user changes.
  ref.watch(authProvider.select((s) => s.user?.id));
  return CartNotifier(ref);
});

// ───────────── Paginated lists ─────────────
class PagedQuery {
  const PagedQuery(this.path, [this.params = const {}]);
  final String path;
  final Map<String, dynamic> params;
  @override
  bool operator ==(Object o) => o is PagedQuery && o.path == path && o.params.toString() == params.toString();
  @override
  int get hashCode => Object.hash(path, params.toString());
}

class PagedState {
  const PagedState({this.items = const [], this.page = 0, this.lastPage = 1, this.loading = false, this.error});
  final List<Map<String, dynamic>> items;
  final int page, lastPage;
  final bool loading;
  final Object? error;
  bool get hasMore => page < lastPage;
  PagedState copyWith({List<Map<String, dynamic>>? items, int? page, int? lastPage, bool? loading, Object? error, bool clearError = false}) =>
      PagedState(
        items: items ?? this.items,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class PagedNotifier extends StateNotifier<PagedState> {
  PagedNotifier(this.api, this.query) : super(const PagedState()) {
    refresh();
  }
  final ApiClient api;
  final PagedQuery query;

  Future<void> refresh() => _load(1);

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    await _load(state.page + 1);
  }

  Future<void> _load(int page) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final r = await api.callPaged((d) => d.get(query.path, queryParameters: {...query.params, 'page': page}));
      final list = (r.data as List).map((e) => Map<String, dynamic>.from(e)).toList();
      state = state.copyWith(
        items: page == 1 ? list : [...state.items, ...list],
        page: (r.meta['current_page'] ?? page) as int,
        lastPage: (r.meta['last_page'] ?? page) as int,
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e);
    }
  }
}

final pagedProvider = StateNotifierProvider.autoDispose.family<PagedNotifier, PagedState, PagedQuery>(
  (ref, q) => PagedNotifier(ref.read(apiClientProvider), q),
);

final bannersProvider = FutureProvider.autoDispose<List<String>>((ref) async {
  final d = await ref.read(apiClientProvider).call((d) => d.get('/banners'));
  return (d as List).map((e) => e['image'].toString()).toList();
});
