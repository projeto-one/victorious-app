import 'package:flutter/foundation.dart';

import 'models.dart';
import 'repository.dart';

/// Estado compartilhado entre as abas: perfil, devocional do dia, estatísticas, favoritos.
class AppData extends ChangeNotifier {
  AppData._();
  static final AppData I = AppData._();

  Profile? profile;
  Devotional? today;
  UserStats stats = UserStats.empty();
  InProgress? inProgress;
  Set<String> completed = {};
  Set<String> favorites = {};
  bool loading = true;
  String? error;

  Future<void> refresh() async {
    error = null;
    try {
      final r = await Future.wait([
        Repo.I.myProfile(),
        Repo.I.todaysDevotional(),
        Repo.I.myStats(),
        Repo.I.continueListening(),
        Repo.I.completedIds(),
        Repo.I.favoriteIds(),
      ]);
      profile = r[0] as Profile?;
      today = r[1] as Devotional?;
      stats = r[2] as UserStats;
      inProgress = r[3] as InProgress?;
      completed = r[4] as Set<String>;
      favorites = r[5] as Set<String>;
    } catch (e) {
      error = friendlyError(e);
    }
    loading = false;
    notifyListeners();
  }

  void reset() {
    profile = null;
    today = null;
    stats = UserStats.empty();
    inProgress = null;
    completed = {};
    favorites = {};
    loading = true;
  }

  Future<void> toggleFavorite(String id) async {
    final value = !favorites.contains(id);
    value ? favorites.add(id) : favorites.remove(id);
    notifyListeners();
    try {
      await Repo.I.setFavorite(id, value);
    } catch (_) {
      value ? favorites.remove(id) : favorites.add(id);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> markCompleted(String id) async {
    await Repo.I.complete(id);
    completed.add(id);
    stats = await Repo.I.myStats();
    inProgress = await Repo.I.continueListening();
    notifyListeners();
  }

  void setAvatar(String url) {
    if (profile == null) return;
    profile = Profile(
        id: profile!.id, name: profile!.name, email: profile!.email, phone: profile!.phone, avatarUrl: url);
    notifyListeners();
  }
}
