import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';

/// How a QR code is read: the camera screen (a stand-in in tests). Gives the text of the code.
final scanInviteProvider = Provider<Future<String?> Function(BuildContext)>(
  (ref) =>
      (context) => Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const ScanInviteScreen()),
      ),
);

/// Join a group with its QR code or invite link. The person sees which group it is, may write a
/// note for the admin, and sends a request: they join once the admin accepts it.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key, this.initialToken});

  /// From a link or QR code opened outside the app.
  final String? initialToken;

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  late final TextEditingController _input = TextEditingController(
    text: widget.initialToken == null
        ? ''
        : inviteLinkFor(widget.initialToken!),
  );
  final _note = TextEditingController();
  String? _token;
  InvitePreview? _preview;
  String? _error;
  bool _busy = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialToken != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _check(_input.text);
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Reads the link and shows which group it opens.
  Future<void> _check(String text) async {
    final l10n = AppLocalizations.of(context);
    final token = parseInviteToken(text);
    if (token == null) {
      setState(() => _error = l10n.joinInvalid);
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final preview = await ref
          .read(groupsApiProvider)
          .previewInviteLink(token);
      if (mounted) {
        setState(() {
          _token = token;
          _preview = preview;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = groupErrorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scan() async {
    final text = await ref.read(scanInviteProvider)(context);
    if (text == null || !mounted) return;
    _input.text = text;
    await _check(text);
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final note = _note.text.trim();
      await ref
          .read(groupsApiProvider)
          .joinViaLink(_token!, note: note.isEmpty ? null : note);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = groupErrorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _errorText(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      _error!,
      key: const Key('join-error'),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final p = _preview;
    final List<Widget> children;
    if (_sent) {
      children = [
        const Icon(Icons.mark_email_read_outlined, size: 56, color: navy),
        const SizedBox(height: 12),
        Text(
          l10n.joinSentTitle,
          key: const Key('join-sent'),
          textAlign: TextAlign.center,
          style: text.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(l10n.joinSentBody(p!.groupName), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('join-done'),
          onPressed: () => context.go('/chats'),
          child: Text(l10n.joinDone),
        ),
      ];
    } else if (p == null) {
      children = [
        Text(l10n.joinBody, style: text.bodyLarge),
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const Key('join-scan'),
          onPressed: _busy ? null : _scan,
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l10n.joinScan),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(l10n.joinOr),
              ),
              const Expanded(child: Divider()),
            ],
          ),
        ),
        TextField(
          key: const Key('join-link'),
          controller: _input,
          decoration: InputDecoration(
            labelText: l10n.joinField,
            hintText: 'dutylink:///join/…',
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: _busy ? null : _check,
        ),
        if (_error != null) _errorText(context),
        const SizedBox(height: 16),
        OutlinedButton(
          key: const Key('join-check'),
          onPressed: _busy ? null : () => _check(_input.text),
          child: Text(l10n.joinContinue),
        ),
      ];
    } else {
      children = [
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: navy,
              foregroundColor: white,
              child: Icon(Icons.groups_outlined),
            ),
            title: Text(
              p.groupName,
              key: const Key('join-group-name'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              [
                if (p.communityName != null) p.communityName!,
                l10n.joinAdmin(p.adminName),
                l10n.joinMembers(p.memberCount),
              ].join(' · '),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (p.isMember) ...[
          Text(l10n.joinAlreadyMember, key: const Key('join-member')),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('join-done'),
            onPressed: () => context.go('/chats'),
            child: Text(l10n.joinDone),
          ),
        ] else ...[
          if (p.pending)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.joinAlreadyAsked,
                key: const Key('join-pending'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          Text(l10n.joinApprovalNote),
          const SizedBox(height: 12),
          TextField(
            key: const Key('join-note'),
            controller: _note,
            maxLength: 300,
            maxLines: 3,
            minLines: 2,
            decoration: InputDecoration(
              labelText: l10n.joinNote,
              hintText: l10n.joinNoteHint,
            ),
          ),
          if (_error != null) _errorText(context),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('join-send'),
            onPressed: _busy ? null : _send,
            icon: const Icon(Icons.send),
            label: Text(p.pending ? l10n.joinUpdate : l10n.joinSend),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('join-other'),
            onPressed: _busy
                ? null
                : () => setState(() {
                    _preview = null;
                    _token = null;
                    _error = null;
                  }),
            child: Text(l10n.joinOtherLink),
          ),
        ],
      ];
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.joinTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            ...children,
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

/// The camera, reading a group's QR code. Gives back the link it holds.
class ScanInviteScreen extends StatefulWidget {
  const ScanInviteScreen({super.key});

  @override
  State<ScanInviteScreen> createState() => _ScanInviteScreenState();
}

class _ScanInviteScreenState extends State<ScanInviteScreen> {
  bool _done = false;

  void _detected(BarcodeCapture capture) {
    if (_done) return;
    for (final code in capture.barcodes) {
      final value = code.rawValue;
      if (value != null && parseInviteToken(value) != null) {
        _done = true;
        Navigator.of(context).pop(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.joinScan)),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: _detected,
            errorBuilder: (context, error) => ColoredBox(
              color: surfaceSoft,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.joinCameraProblem,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: white, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: heroOverlay,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.joinScanHelp,
                textAlign: TextAlign.center,
                style: const TextStyle(color: white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
