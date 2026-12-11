import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import 'auth_messages.dart';
import 'auth_repository.dart';

/// Seconds before a new code can be requested (spec: resend after 60 s).
const otpResendSeconds = 60;

/// What the code is for: signing in with a code, confirming a new account, or a forgotten password.
enum OtpMode { login, signup, reset }

/// What the code screen is opened with.
class OtpArgs {
  const OtpArgs(this.sentTo, [this.mode = OtpMode.login]);

  /// The email or the E.164 number the code was sent to.
  final String sentTo;
  final OtpMode mode;
}

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.sentTo, this.mode = OtpMode.login});

  /// The email (new accounts, forgotten passwords) or the E.164 number (SMS sign-in) the code was
  /// sent to.
  final String sentTo;
  final OtpMode mode;

  bool get byEmail => sentTo.contains('@');

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _secondsLeft = otpResendSeconds;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = otpResendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
      }
      if (mounted) setState(() => _secondsLeft = _secondsLeft - 1);
    });
  }

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context);
    if (_controller.text.length != 6 || _verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      if (widget.byEmail) {
        await auth.verifyEmailCode(
          widget.sentTo,
          _controller.text,
          reset: widget.mode == OtpMode.reset,
        );
      } else {
        await auth.verifyOtp(widget.sentTo, _controller.text);
      }
      // On success the session stream changes and the router moves on; after a forgotten
      // password, a new one is set first.
      if (widget.mode == OtpMode.reset && mounted) context.go('/set-password');
    } catch (e) {
      if (mounted) {
        // Clear first: clearing fires onChanged, which would erase the error.
        _controller.clear();
        setState(() => _error = authFailureMessage(l10n, e));
        _focus.requestFocus();
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final auth = ref.read(authRepositoryProvider);
      if (!widget.byEmail) {
        await auth.requestOtp(widget.sentTo);
      } else if (widget.mode == OtpMode.reset) {
        await auth.sendPasswordResetCode(widget.sentTo);
      } else {
        await auth.resendSignUpCode(widget.sentTo);
      }
      _startTimer();
      messenger.showSnackBar(SnackBar(content: Text(l10n.otpResent)));
    } catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final canResend = _secondsLeft <= 0;
    final box = PinTheme(
      width: 48,
      height: 56,
      textStyle: text.headlineSmall,
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Readable(
          maxWidth: Breakpoints.form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.otpTitle, style: text.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  widget.byEmail
                      ? l10n.otpSentToEmail(widget.sentTo)
                      : l10n.otpSentTo(widget.sentTo),
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 32),
                Center(
                  child: Pinput(
                    length: 6,
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: true,
                    defaultPinTheme: box,
                    focusedPinTheme: box.copyWith(
                      decoration: box.decoration!.copyWith(
                        border: Border.all(color: scheme.primary, width: 2),
                      ),
                    ),
                    errorPinTheme: box.copyWith(
                      decoration: box.decoration!.copyWith(
                        border: Border.all(color: scheme.error, width: 2),
                      ),
                    ),
                    forceErrorState: _error != null,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    onCompleted: (_) => _verify(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(color: scheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _verifying ? null : _verify,
                  child: _verifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.otpVerify),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: canResend ? _resend : null,
                  child: Text(
                    canResend ? l10n.otpResend : l10n.otpResendIn(_secondsLeft),
                  ),
                ),
                TextButton(
                  onPressed: () => context.pop(),
                  child: Text(
                    widget.byEmail ? l10n.otpChangeEmail : l10n.otpChangeNumber,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
