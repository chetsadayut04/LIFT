import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/database/database_helper.dart';
import '../../core/database/routine_dao.dart';

String _localAvatarPrefKey(String userId) => 'local_avatar_data_$userId';

class LocalAvatarNotifier extends StateNotifier<String?> {
  final String? _userId;

  LocalAvatarNotifier(this._userId) : super(null) {
    _load();
  }

  Future<void> _load() async {
    final userId = _userId;
    if (userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_localAvatarPrefKey(userId));
    if (mounted) {
      state = stored;
    }
  }

  Future<void> setLocalAvatar(String dataUrl) async {
    final userId = _userId;
    if (userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localAvatarPrefKey(userId), dataUrl);
    if (mounted) {
      state = dataUrl;
    }
  }

  Future<void> clear() async {
    final userId = _userId;
    if (userId != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localAvatarPrefKey(userId));
    }
    if (mounted) {
      state = null;
    }
  }
}

class AuthNotifier extends StateNotifier<User?> {
  final Ref _ref;
  late final StreamSubscription<AuthState> _authSubscription;
  final SupabaseClient _client = Supabase.instance.client;

  AuthNotifier(this._ref) : super(Supabase.instance.client.auth.currentUser) {
    _authSubscription = _client.auth.onAuthStateChange.listen((data) {
      state = data.session?.user;
    });
  }

  Future<void> signInWithEmail(String email, String password) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: (displayName != null && displayName.trim().isNotEmpty)
          ? {'full_name': displayName.trim(), 'name': displayName.trim()}
          : null,
    );
  }

  Future<void> updateDisplayName(String name) async {
    final response = await _client.auth.updateUser(
      UserAttributes(data: {'full_name': name.trim(), 'name': name.trim()}),
    );
    if (response.user != null) {
      state = response.user;
    }
  }

  Future<void> updateAvatarUrl(String url) async {
    await _ref.read(localAvatarProvider.notifier).clear();
    final response = await _client.auth.updateUser(
      UserAttributes(data: {'avatar_url': url}),
    );
    if (response.user != null) {
      state = response.user;
    }
  }

  ({String ext, String mimeType}) _normalizeImageFormat(String extension) {
    final cleaned = extension
        .split('?')
        .first
        .replaceAll('.', '')
        .trim()
        .toLowerCase();
    switch (cleaned) {
      case 'png':
        return (ext: 'png', mimeType: 'image/png');
      case 'webp':
        return (ext: 'webp', mimeType: 'image/webp');
      case 'gif':
        return (ext: 'gif', mimeType: 'image/gif');
      case 'jpg':
      case 'jpeg':
      default:
        return (ext: 'jpg', mimeType: 'image/jpeg');
    }
  }

  bool _isValidImageBytes(Uint8List bytes, String ext) {
    if (bytes.length < 12) return false;
    switch (ext) {
      case 'jpg':
        return bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
      case 'png':
        return bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47;
      case 'webp':
        return bytes[0] == 0x52 &&
            bytes[1] == 0x49 &&
            bytes[2] == 0x46 &&
            bytes[3] == 0x46 &&
            bytes[8] == 0x57 &&
            bytes[9] == 0x45 &&
            bytes[10] == 0x42 &&
            bytes[11] == 0x50;
      case 'gif':
        return bytes[0] == 0x47 &&
            bytes[1] == 0x49 &&
            bytes[2] == 0x46 &&
            bytes[3] == 0x38;
      default:
        return false;
    }
  }

  Future<void> _deleteStorageAvatar(String? avatarUrl, String userId) async {
    if (avatarUrl == null || avatarUrl.isEmpty) return;
    const marker = '/storage/v1/object/public/avatars/';
    final idx = avatarUrl.indexOf(marker);
    if (idx == -1) return;
    final path = Uri.decodeFull(avatarUrl.substring(idx + marker.length))
        .split('?')
        .first;
    if (!path.startsWith('$userId/')) return;
    try {
      await _client.storage.from('avatars').remove([path]);
    } catch (_) {}
  }

  Future<String> uploadAvatar(Uint8List bytes, String extension) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    if (bytes.isEmpty || bytes.length > 2 * 1024 * 1024) {
      throw Exception('Image file must be under 2 MB');
    }

    final format = _normalizeImageFormat(extension);
    if (!_isValidImageBytes(bytes, format.ext)) {
      throw Exception('Unsupported or invalid image file');
    }

    final previousAvatarUrl = user.userMetadata?['avatar_url'] as String?;
    final fileName =
        '${user.id}/${DateTime.now().millisecondsSinceEpoch}.${format.ext}';

    try {
      await _client.storage
          .from('avatars')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              contentType: format.mimeType,
              upsert: true,
            ),
          );

      final publicUrl = _client.storage.from('avatars').getPublicUrl(fileName);
      await updateAvatarUrl(publicUrl);
      await _deleteStorageAvatar(previousAvatarUrl, user.id);
      return publicUrl;
    } catch (e) {
      final err = e.toString().toLowerCase();
      final isStorageUnavailable =
          e is StorageException ||
          err.contains('bucket') ||
          err.contains('row-level security') ||
          err.contains('not found') ||
          err.contains('unauthorized');
      if (!isStorageUnavailable) rethrow;

      // Keep local fallback reasonable in size and never bloat the Auth JWT.
      if (bytes.length > 1500 * 1024) {
        throw Exception('Image file is too large');
      }
      final dataUrl = 'data:${format.mimeType};base64,${base64Encode(bytes)}';
      await _ref.read(localAvatarProvider.notifier).setLocalAvatar(dataUrl);
      return dataUrl;
    }
  }

  Future<void> removeAvatar() async {
    final user = _client.auth.currentUser;
    final previousAvatarUrl = user?.userMetadata?['avatar_url'] as String?;
    await _ref.read(localAvatarProvider.notifier).clear();
    final response = await _client.auth.updateUser(
      UserAttributes(data: {'avatar_url': null}),
    );
    if (response.user != null) {
      state = response.user;
    }
    if (user != null) {
      await _deleteStorageAvatar(previousAvatarUrl, user.id);
    }
  }

  Future<void> updatePassword(String newPassword) async {
    final response = await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
    if (response.user != null) {
      state = response.user;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: kIsWeb ? 'https://lift-9ecb1.web.app' : null,
    );
  }

  Future<void> deleteAccount() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final response = await _client.functions.invoke('delete-account');
    if (response.status != 200) {
      throw Exception('Failed to delete account');
    }

    await _ref.read(localAvatarProvider.notifier).clear();
    try {
      await DatabaseHelper.clearAllLocalData();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(DatabaseHelper.lastCachedUserIdKey);
    } catch (e) {
      if (kDebugMode) {
        print('Error clearing local cache on deleteAccount: $e');
      }
    }
    await _client.auth.signOut();
  }

  Future<void> signOut() async {
    try {
      await RoutineDao().syncUnsyncedRoutines();
    } catch (_) {}
    try {
      await DatabaseHelper.clearAllLocalData();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(DatabaseHelper.lastCachedUserIdKey);
    } catch (e) {
      if (kDebugMode) {
        print('Error clearing local cache on signOut: $e');
      }
    }
    await _client.auth.signOut();
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, User?>((ref) {
  return AuthNotifier(ref);
});

final localAvatarProvider = StateNotifierProvider<LocalAvatarNotifier, String?>(
  (ref) {
    final userId = ref.watch(authProvider.select((user) => user?.id));
    return LocalAvatarNotifier(userId);
  },
);

class PasswordRecoveryNotifier extends StateNotifier<bool> {
  late final StreamSubscription<AuthState> _sub;

  PasswordRecoveryNotifier() : super(_checkInitialRecovery()) {
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        state = true;
      } else if (data.event == AuthChangeEvent.signedOut) {
        state = false;
      }
    });
  }

  static bool _checkInitialRecovery() {
    if (kIsWeb) {
      final uri = Uri.base;
      return uri.fragment.contains('type=recovery') ||
          uri.queryParameters['type'] == 'recovery' ||
          uri.toString().contains('type=recovery');
    }
    return false;
  }

  void completeRecovery() {
    state = false;
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final passwordRecoveryProvider =
    StateNotifierProvider<PasswordRecoveryNotifier, bool>((ref) {
      return PasswordRecoveryNotifier();
    });
