import 'package:equatable/equatable.dart';

/// A daily delivery session.
class DeliveryBatch extends Equatable {
  const DeliveryBatch({
    required this.id,
    required this.name,
    required this.deliveryDate,
    required this.createdAt,
  });

  final String id;
  final String name;
  final DateTime deliveryDate;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, name, deliveryDate, createdAt];
}
