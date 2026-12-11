import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/widgets/dayflow_button.dart';
import 'package:daysflow/core/widgets/dayflow_text_field.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  final _nameController = TextEditingController();
  int _pageIndex = 0;

  static const _slides = [
    (
      icon: Icons.calendar_month_rounded,
      title: AppStrings.onboardingSlide1Title,
      body: AppStrings.onboardingSlide1Body,
    ),
    (
      icon: Icons.notifications_active_rounded,
      title: AppStrings.onboardingSlide2Title,
      body: AppStrings.onboardingSlide2Body,
    ),
    (
      icon: Icons.insights_rounded,
      title: AppStrings.onboardingSlide3Title,
      body: AppStrings.onboardingSlide3Body,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    final allow = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.notificationRationaleTitle),
        content: const Text(AppStrings.notificationRationaleBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.notNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.allowNotifications),
          ),
        ],
      ),
    );

    if (!mounted) return;
    var notificationsEnabled = false;
    if (allow == true) {
      notificationsEnabled =
          await ref.read(notificationServiceProvider).requestPermission();
    }
    if (!mounted) return;
    await ref.read(profileSettingsProvider.notifier).updateSettings(
          (s) => s.copyWith(notificationsEnabled: notificationsEnabled),
        );
    await ref.read(profileSettingsProvider.notifier).completeOnboarding(
          displayName: _nameController.text,
        );
    if (!mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    final isLast = _pageIndex == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: TextButton(
                  onPressed: _finishOnboarding,
                  child: const Text(AppStrings.skip),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 24),
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            slide.icon,
                            size: 56,
                            color: colors.accent,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          slide.title,
                          style: Theme.of(context).textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          slide.body,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: colors.secondaryText,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        if (index == _slides.length - 1) ...[
                          const SizedBox(height: 28),
                          DayFlowTextField(
                            controller: _nameController,
                            label: AppStrings.onboardingNameLabel,
                            hint: AppStrings.onboardingNameHint,
                            maxLength: 32,
                            textInputAction: TextInputAction.done,
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final selected = i == _pageIndex;
                      return Semantics(
                        label: 'Slide ${i + 1} of ${_slides.length}',
                        selected: selected,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: selected ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: selected ? colors.accent : colors.border,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  DayFlowPrimaryButton(
                    label: isLast ? AppStrings.getStarted : AppStrings.next,
                    onPressed: () {
                      if (isLast) {
                        _finishOnboarding();
                      } else {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
