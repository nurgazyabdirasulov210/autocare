import 'package:flutter/material.dart';

import '../../core/enums/job_status.dart';
import '../../core/widgets.dart';

class UpcomingJobHeading extends StatelessWidget {
  const UpcomingJobHeading({super.key, required this.status});
  final JobStatus status;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Ближайшая запись',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )),
        StatusBadge(status, compact: true),
      ],
    );
  }
}
