// Owner: Member B
import 'package:flutter/material.dart';

import '../models/scholarship.dart';

/// Compact chip showing a scholarship's name. Tappable when [onTap] is set.
class ScholarshipChip extends StatelessWidget {
  const ScholarshipChip({super.key, required this.scholarship, this.onTap});

  final Scholarship scholarship;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tooltip = scholarship.provider.isEmpty
        ? scholarship.name
        : '${scholarship.name}\n${scholarship.provider}';
    final chip = onTap == null
        ? Chip(
            label: Text(scholarship.name),
            visualDensity: VisualDensity.compact,
          )
        : ActionChip(
            label: Text(scholarship.name),
            onPressed: onTap,
            visualDensity: VisualDensity.compact,
          );
    return Tooltip(message: tooltip, child: chip);
  }
}
