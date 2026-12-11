import 'dart:async';

import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProfileSettingsState {
  const ProfileSettingsState({required this.profile, required this.settings});

  final UserProfile profile;
  final AppSettings settings;

  ProfileSettingsState copyWith({UserProfile? profile, AppSettings? settings}) {
    return ProfileSettingsState(
      profile: profile ?? this.profile,
      settings: settings ?? this.settings,
    );
  }
}

class ProfileSettingsNotifier extends AsyncNotifier<ProfileSettingsState> {
  @override
  Future<ProfileSettingsState> build() async {
    final repo = ref.watch(profileSettingsRepositoryProvider);
    final profile = await repo.getProfile();
    final settings = await repo.getSettings();
    return ProfileSettingsState(profile: profile, settings: settings);
  }

  Future<void> updateDisplayName(String name) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final trimmed = name.trim();
    final updated = current.profile.copyWith(
      name: trimmed.isEmpty ? 'there' : trimmed,
    );
    await ref.read(profileSettingsRepositoryProvider).saveProfile(updated);
    state = AsyncData(current.copyWith(profile: updated));
  }

  Future<void> updateProfileImage(String? path) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = path == null
        ? current.profile.copyWith(clearProfileImagePath: true)
        : current.profile.copyWith(profileImagePath: path);
    await ref.read(profileSettingsRepositoryProvider).saveProfile(updated);
    state = AsyncData(current.copyWith(profile: updated));
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    await _saveSettings((s) => s.copyWith(themeMode: mode));
  }

  Future<void> completeOnboarding({String? displayName}) async {
    if (displayName != null) {
      await updateDisplayName(displayName);
    }
    await _saveSettings((s) => s.copyWith(onboardingCompleted: true));
  }

  Future<void> updateSettings(AppSettings Function(AppSettings) transform) =>
      _saveSettings(transform);

  Future<void> clearAllData() async {
    await ref.read(notificationServiceProvider).cancelAll();
    await ref.read(profileSettingsRepositoryProvider).clearAllData();
    ref.invalidateSelf();
  }

  Future<void> _saveSettings(
    AppSettings Function(AppSettings) transform,
  ) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final next = transform(current.settings);
    await ref.read(profileSettingsRepositoryProvider).saveSettings(next);
    state = AsyncData(current.copyWith(settings: next));
    unawaited(ref.read(reminderReschedulerProvider)());
  }
}

final profileSettingsProvider =
    AsyncNotifierProvider<ProfileSettingsNotifier, ProfileSettingsState>(
      ProfileSettingsNotifier.new,
    );
