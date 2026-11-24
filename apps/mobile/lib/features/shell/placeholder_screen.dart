import 'package:flutter/material.dart';

import '../../app/hero_banner.dart';

/// Temporary screen for a tab; replaced by real screens in later phases.
/// The page title sits in a hero banner (photograph under the navy tint).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.description,
    this.footer,
    this.floatingAction,
  });

  final String title;
  final String description;
  final Widget? footer;
  final Widget? floatingAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      floatingActionButton: floatingAction,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HeroBanner(
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.of(context).padding.top + 24,
              24,
              28,
            ),
            title: title,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(description, style: text.bodyMedium),
                if (footer != null) ...[const SizedBox(height: 16), footer!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
