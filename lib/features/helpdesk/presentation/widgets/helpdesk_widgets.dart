import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/helpdesk_repository.dart';

Color helpdeskStatusColor(HelpdeskStatus status) => switch (status) {
      HelpdeskStatus.newRequest => AppColors.success,
      HelpdeskStatus.open || HelpdeskStatus.inProgress => AppColors.iconAmber,
      HelpdeskStatus.closed => AppColors.error,
    };

String formatHelpdeskDate(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day-$month-${local.year}';
}

String formatHelpdeskDateTime(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final meridiem = local.hour < 12 ? 'AM' : 'PM';
  return '${formatHelpdeskDate(local)}, ${hour.toString().padLeft(2, '0')}:$minute $meridiem';
}

class HelpdeskStatusBadge extends StatelessWidget {
  const HelpdeskStatusBadge({super.key, required this.status});

  final HelpdeskStatus status;

  @override
  Widget build(BuildContext context) {
    final color = helpdeskStatusColor(status);
    final background = switch (status) {
      HelpdeskStatus.newRequest => AppColors.greenTint,
      HelpdeskStatus.open || HelpdeskStatus.inProgress => AppColors.amberTint,
      HelpdeskStatus.closed => AppColors.redTint,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class HelpdeskUrgentBadge extends StatelessWidget {
  const HelpdeskUrgentBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.redTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Urgent',
        style: TextStyle(
          color: AppColors.error,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class HelpdeskErrorMessage extends StatelessWidget {
  const HelpdeskErrorMessage({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.support_agent_rounded,
              color: AppColors.grey,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
