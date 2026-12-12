import 'parcel.dart';

/// Status changes allowed from [current]. Going back to pending is only
/// possible from delivered, failed or returned (undo a mistake).
List<ParcelStatus> allowedStatusChanges(ParcelStatus current) =>
    switch (current) {
      ParcelStatus.pending => const [
        ParcelStatus.outForDelivery,
        ParcelStatus.delivered,
        ParcelStatus.failed,
        ParcelStatus.returned,
      ],
      ParcelStatus.outForDelivery => const [
        ParcelStatus.delivered,
        ParcelStatus.failed,
        ParcelStatus.returned,
      ],
      ParcelStatus.delivered => const [ParcelStatus.pending],
      ParcelStatus.failed => const [
        ParcelStatus.pending,
        ParcelStatus.outForDelivery,
        ParcelStatus.returned,
      ],
      ParcelStatus.returned => const [ParcelStatus.pending],
    };

bool canChangeStatus(ParcelStatus from, ParcelStatus to) =>
    allowedStatusChanges(from).contains(to);
