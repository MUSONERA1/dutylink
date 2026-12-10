import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// Crop a picture and see the result in place before it is saved. Returns the bytes to save
/// (a JPEG), or null when the person backs out. [banner] crops a wide 16:9 picture, otherwise a
/// round group picture (square, shown as a circle).
Future<Uint8List?> editGroupImage(
  BuildContext context, {
  required Uint8List picked,
  required bool banner,
  required String groupName,
}) async {
  final cropped = await Navigator.of(context).push<Uint8List>(
    MaterialPageRoute(
      builder: (_) => _CropScreen(picked: picked, banner: banner),
    ),
  );
  if (cropped == null || !context.mounted) return null;
  final jpeg = _toJpeg(cropped, banner ? 1600 : 768);
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) =>
          _PreviewScreen(bytes: jpeg, banner: banner, groupName: groupName),
    ),
  );
  return ok == true ? jpeg : null;
}

/// The cropped picture as a JPEG no wider than [maxSide] pixels (keeps uploads small).
Uint8List _toJpeg(Uint8List bytes, int maxSide) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;
  final scaled = decoded.width > maxSide
      ? img.copyResize(decoded, width: maxSide)
      : decoded;
  return Uint8List.fromList(img.encodeJpg(scaled, quality: 85));
}

class _CropScreen extends StatefulWidget {
  const _CropScreen({required this.picked, required this.banner});

  final Uint8List picked;
  final bool banner;

  @override
  State<_CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<_CropScreen> {
  final _controller = CropController();
  bool _working = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.banner ? l10n.cropBannerTitle : l10n.cropPhotoTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(l10n.cropHelp, textAlign: TextAlign.center),
          ),
          Expanded(
            child: Crop(
              image: widget.picked,
              controller: _controller,
              aspectRatio: widget.banner ? 16 / 9 : 1,
              withCircleUi: !widget.banner,
              interactive: true,
              baseColor: Colors.black,
              maskColor: Colors.black.withValues(alpha: 0.55),
              onCropped: (result) {
                switch (result) {
                  case CropSuccess(:final croppedImage):
                    Navigator.of(context).pop(croppedImage);
                  case CropFailure():
                    setState(() => _working = false);
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
                }
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('crop-cancel'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('crop-next'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _working
                          ? null
                          : () {
                              setState(() => _working = true);
                              _controller.crop();
                            },
                      child: Text(l10n.cropPreview),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The result shown where it will appear, with Save and Back.
class _PreviewScreen extends StatelessWidget {
  const _PreviewScreen({
    required this.bytes,
    required this.banner,
    required this.groupName,
  });

  final Uint8List bytes;
  final bool banner;
  final String groupName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cropPreviewTitle)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                if (banner)
                  // How the group page will look.
                  Container(
                    key: const Key('preview-banner'),
                    height: 260,
                    alignment: Alignment.bottomCenter,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: navy,
                      image: DecorationImage(
                        image: MemoryImage(bytes),
                        fit: BoxFit.cover,
                      ),
                    ),
                    foregroundDecoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x331B3168), Color(0xCC1B3168)],
                      ),
                    ),
                    child: Text(
                      groupName,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: onBrand,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  )
                else ...[
                  const SizedBox(height: 32),
                  Center(
                    child: CircleAvatar(
                      key: const Key('preview-photo'),
                      radius: 72,
                      backgroundImage: MemoryImage(bytes),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // And in a list, small.
                  ListTile(
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundImage: MemoryImage(bytes),
                    ),
                    title: Text(groupName),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.cropNotSavedYet,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('preview-back'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(l10n.cropDiscard),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('preview-save'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
