import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/service_providers.dart';
import '../viewmodel/auth_viewmodel.dart';

/// True while a student is looking around without an account. It only decides
/// which pages the router opens; signing in turns it off.
class GuestMode extends Notifier<bool> {
  static const _key = 'guest_mode_v1';

  @override
  bool build() {
    final signedIn =
        ref.watch(authViewModelProvider.select((s) => s.isLoggedIn));
    final prefs = ref.read(sharedPreferencesProvider);
    if (signedIn) {
      if (prefs.getBool(_key) ?? false) prefs.remove(_key);
      return false;
    }
    return prefs.getBool(_key) ?? false;
  }

  void enter() {
    ref.read(sharedPreferencesProvider).setBool(_key, true);
    state = true;
  }
}

final guestModeProvider = NotifierProvider<GuestMode, bool>(GuestMode.new);

/// Pages that need no account. Tests, history and the tutor do.
const openRoutes = {
  '/home',
  '/syllabus',
  '/state-gk',
  '/current-affairs-gk',
  '/exams-hub',
  '/pyq-hub',
  '/mock-hub',
  '/grammar-hub',
  '/learn',
  '/gk-map',
  '/bookmarks',
};

/// Readable by anyone at any time, including before onboarding.
const legalRoutes = {'/privacy', '/terms'};
