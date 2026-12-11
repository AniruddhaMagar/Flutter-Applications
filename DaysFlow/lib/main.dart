import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_theme.dart';
import 'package:daysflow/presentation/navigation/app_router.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: DayFlowApp()));
}

class DayFlowApp extends ConsumerWidget {
  const DayFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode =
        ref.watch(profileSettingsProvider).valueOrNull?.settings.themeMode ??
            ThemeMode.system;

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
