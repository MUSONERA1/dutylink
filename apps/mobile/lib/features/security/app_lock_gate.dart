import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'lock.dart';

/// Covers the whole app with a lock when app lock is on: when DutyLink starts, and when it comes
/// back after staying in the background longer than the chosen time. The fingerprint, face or screen
/// lock of the phone opens it. Locked chats close again whenever DutyLink goes to the background.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _checkedStart = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = ref.read(lockSettingsProvider);
    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
      ref.read(lockedChatsOpenProvider.notifier).state = false;
    } else if (state == AppLifecycleState.resumed && _leftAt != null) {
      final away = DateTime.now().difference(_leftAt!).inSeconds;
      _leftAt = null;
      if (settings.appLock && away >= settings.lockAfter) {
        setState(() => _locked = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(lockSettingsProvider);
    // When DutyLink starts with app lock on, it opens locked.
    if (settings.loaded && !_checkedStart) {
      _checkedStart = true;
      if (settings.appLock) _locked = true;
    }
    return Stack(
      children: [
        widget.child,
        if (_locked)
          Positioned.fill(
            child: LockScreen(onOpened: () => setState(() => _locked = false)),
          ),
      ],
    );
  }
}

/// "DutyLink is locked": asks for the fingerprint at once, and again with the button.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key, required this.onOpened});

  final VoidCallback onOpened;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (_asking || !mounted) return;
    setState(() => _asking = true);
    final ok = await ref
        .read(deviceAuthProvider)
        .authenticate(AppLocalizations.of(context).lockReason);
    if (!mounted) return;
    setState(() => _asking = false);
    if (ok) widget.onOpened();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Material(
      key: const Key('app-locked'),
      child: Container(
        decoration: const BoxDecoration(gradient: brandGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      color: white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      size: 48,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.lockTitle,
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(color: white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.lockBody,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: const Color(0xE6FFFFFF),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    key: const Key('unlock'),
                    style: FilledButton.styleFrom(
                      backgroundColor: white,
                      foregroundColor: navy,
                    ),
                    onPressed: _asking ? null : _unlock,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(l10n.lockUnlock),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
