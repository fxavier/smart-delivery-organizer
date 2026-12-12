import 'package:flutter/material.dart';

import '../../features/parcels/domain/parcel.dart';

/// pt-PT label for a parcel status.
String parcelStatusLabel(ParcelStatus status) => switch (status) {
  ParcelStatus.pending => 'Pendente',
  ParcelStatus.outForDelivery => 'Em distribuição',
  ParcelStatus.delivered => 'Entregue',
  ParcelStatus.failed => 'Falhada',
  ParcelStatus.returned => 'Devolvida',
};

/// Compact coloured label for a parcel status.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final ParcelStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      ParcelStatus.pending => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      ParcelStatus.outForDelivery => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      ParcelStatus.delivered => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      ParcelStatus.failed => (scheme.errorContainer, scheme.onErrorContainer),
      ParcelStatus.returned => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        parcelStatusLabel(status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}

/// Small warning badge for parcels that require review.
class ReviewBadge extends StatelessWidget {
  const ReviewBadge({super.key, this.label = 'Rever'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag, size: 14, color: scheme.onErrorContainer),
          const SizedBox(width: 2),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onErrorContainer),
          ),
        ],
      ),
    );
  }
}
