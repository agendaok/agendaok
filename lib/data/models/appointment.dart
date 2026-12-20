import '../../core/scheduling/time_slot.dart';
import 'appointment_status.dart';

class Appointment {
  final String id;
  final String ownerUid;
  final String? professionalId;
  final String clientName;
  final String clientPhone;
  final String serviceName;
  final num price;
  final DateTime date;
  final TimeSlot slot;
  final int durationMin;
  final AppointmentStatus status;
  final DateTime createdAt;
  final DateTime expireAt;

  const Appointment({
    this.id = '',
    required this.ownerUid,
    this.professionalId,
    required this.clientName,
    required this.clientPhone,
    this.serviceName = '',
    this.price = 0,
    required this.date,
    required this.slot,
    this.durationMin = 30,
    this.status = AppointmentStatus.pending,
    required this.createdAt,
    required this.expireAt,
  });

  Appointment copyWith({
    String? id,
    AppointmentStatus? status,
    String? professionalId,
  }) =>
      Appointment(
        id: id ?? this.id,
        ownerUid: ownerUid,
        professionalId: professionalId ?? this.professionalId,
        clientName: clientName,
        clientPhone: clientPhone,
        serviceName: serviceName,
        price: price,
        date: date,
        slot: slot,
        durationMin: durationMin,
        status: status ?? this.status,
        createdAt: createdAt,
        expireAt: expireAt,
      );

  DateTime get dateOnly => DateTime(date.year, date.month, date.day);

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerUid': ownerUid,
        'professionalId': professionalId,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'serviceName': serviceName,
        'price': price,
        'date': dateOnly.toIso8601String(),
        'slot': slot.formatted,
        'durationMin': durationMin,
        'status': status.id,
        'createdAt': createdAt.toIso8601String(),
        'expireAt': expireAt.toIso8601String(),
      };

  factory Appointment.fromJson(Map<String, dynamic> d) => Appointment(
        id: d['id'] as String? ?? '',
        ownerUid: d['ownerUid'] as String? ?? '',
        professionalId: d['professionalId'] as String?,
        clientName: d['clientName'] as String? ?? '',
        clientPhone: d['clientPhone'] as String? ?? '',
        serviceName: d['serviceName'] as String? ?? '',
        price: (d['price'] ?? 0) as num,
        date: DateTime.parse(d['date'] as String),
        slot: TimeSlot.parse(d['slot'] as String),
        durationMin: d['durationMin'] as int? ?? 30,
        status: AppointmentStatus.fromId(d['status'] as String?),
        createdAt: DateTime.parse(d['createdAt'] as String),
        expireAt: DateTime.parse(d['expireAt'] as String),
      );
}