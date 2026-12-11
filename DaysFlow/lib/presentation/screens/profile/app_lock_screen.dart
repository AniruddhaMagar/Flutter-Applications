import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String _entered = '';
  String? _error;

  void _onDigit(String digit) {
    if (_entered.length >= 4) return;
    setState(() {
      _error = null;
      _entered += digit;
    });
    if (_entered.length == 4) {
      _verify();
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _error = null;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  void _verify() {
    final expectedPin =
        ref.read(profileSettingsProvider).valueOrNull?.settings.appPin;
    if (expectedPin == null || _entered == expectedPin) {
      context.go('/home');
    } else {
      setState(() {
        _error = 'Incorrect PIN. Try again.';
        _entered = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 30,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Unlock ${AppStrings.appName}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your 4-digit PIN to continue',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _entered.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? colors.accent : Colors.transparent,
                        border: Border.all(
                          color: filled ? colors.accent : colors.border,
                          width: 1.8,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 20,
                  child: _error == null
                      ? null
                      : Text(
                          _error!,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: colors.missed),
                        ),
                ),
                const SizedBox(height: 20),
                _PinKeypad(
                  onDigit: _onDigit,
                  onBackspace: _onBackspace,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinKeypad extends StatelessWidget {
  const _PinKeypad({
    required this.onDigit,
    required this.onBackspace,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'back'],
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Column(
        children: rows.map((row) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row.map((key) {
                if (key.isEmpty) {
                  return const SizedBox(width: 68, height: 68);
                }
                if (key == 'back') {
                  return SizedBox(
                    width: 68,
                    height: 68,
                    child: IconButton(
                      tooltip: 'Backspace',
                      onPressed: onBackspace,
                      icon: const Icon(Icons.backspace_outlined),
                    ),
                  );
                }
                return SizedBox(
                  width: 68,
                  height: 68,
                  child: DayFlowCard(
                    onTap: () => onDigit(key),
                    padding: EdgeInsets.zero,
                    semanticLabel: 'Digit $key',
                    child: Center(
                      child: Text(
                        key,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class AppLockSettingsScreen extends ConsumerWidget {
  const AppLockSettingsScreen({super.key});

  Future<void> _setPinDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    String? errorText;
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Set 4-digit PIN'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            decoration: InputDecoration(
              hintText: 'Enter 4 digits',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () {
                final val = controller.text.trim();
                if (val.length != 4 || int.tryParse(val) == null) {
                  setState(() => errorText = 'Enter exactly 4 digits');
                  return;
                }
                Navigator.of(ctx).pop(val);
              },
              child: const Text(AppStrings.save),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (pin == null) return;
    await ref.read(profileSettingsProvider.notifier).updateSettings(
          (s) => s.copyWith(appLockEnabled: true, appPin: pin),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(profileSettingsProvider).valueOrNull?.settings;
    if (settings == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('App Lock & PIN')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DayFlowCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Require PIN on launch'),
                    subtitle: const Text(
                      'Local offline authentication — no account or internet needed.',
                    ),
                    value: settings.appLockEnabled,
                    onChanged: (enabled) async {
                      if (enabled && settings.appPin == null) {
                        await _setPinDialog(context, ref);
                      } else {
                        await ref
                            .read(profileSettingsProvider.notifier)
                            .updateSettings(
                              (s) => s.copyWith(appLockEnabled: enabled),
                            );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: Text(
                      settings.appPin == null ? 'Set 4-digit PIN' : 'Change PIN',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _setPinDialog(context, ref),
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
