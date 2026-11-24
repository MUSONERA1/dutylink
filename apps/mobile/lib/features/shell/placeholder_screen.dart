import 'package:flutter/material.dart';

/// Temporary screen for a tab; replaced by real screens in later phases.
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.headlineMedium),
              const SizedBox(height: 8),
              Text(description, style: text.bodyMedium),
              if (footer != null) ...[const SizedBox(height: 16), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
