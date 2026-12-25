import '../../core/scheduling/time_slot.dart';
import 'appointment_status.dart';

class Appointment {
  static const Object _unset = Object();

  final String id;
  final String ownerUid;
  final String? professionalId;
  final String clientName;
  final String clientPhone;
  final String serviceName;
  final num price;
  final DateTime date;
  final TimeSlot slot;
  final AppointmentStatus status;
  final DateTime createdAt;
  final DateTime expireAt;

  // Extras por rubro (todos opcionales)
  final String? notes;
  final String? petName;
  final List<String>? petAlerts;
  final String? visitType;
  final int? partySize;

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
    this.status = AppointmentStatus.pending,
    required this.createdAt,
    required this.expireAt,
    this.notes,
    this.petName,
    this.petAlerts,
    this.visitType,
    this.partySize,
  });

  Appointment copyWith({
    String? id,
    AppointmentStatus? status,
    Object? professionalId = _unset,
    Object? notes = _unset,
    Object? petName = _unset,
    Object? petAlerts = _unset,
    Object? visitType = _unset,
    Object? partySize = _unset,
  }) =>
      Appointment(
        id: id ?? this.id,
        ownerUid: ownerUid,
        professionalId: identical(professionalId, _unset)
            ? this.professionalId
            : professionalId as String?,
        clientName: clientName,
        clientPhone: clientPhone,
        serviceName: serviceName,
        price: price,
        date: date,
        slot: slot,
        status: status ?? this.status,
        createdAt: createdAt,
        expireAt: expireAt,
        notes: identical(notes, _unset) ? this.notes : notes as String?,
        petName: identical(petName, _unset)
            ? this.petName
            : petName as String?,
        petAlerts: identical(petAlerts, _unset)
            ? this.petAlerts
            : petAlerts as List<String>?,
        visitType: identical(visitType, _unset)
            ? this.visitType
            : visitType as String?,
        partySize: identical(partySize, _unset)
            ? this.partySize
            : partySize as int?,
      );

  DateTime get dateOnly => DateTime(date.year, date.month, date.day);

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'ownerUid': ownerUid,
      'professionalId': professionalId,
      'clientName': clientName,
      'clientPhone': clientPhone,
      'serviceName': serviceName,
      'price': price,
      'date': dateOnly.toIso8601String(),
      'slot': slot.formatted,
      'status': status.id,
      'createdAt': createdAt.toIso8601String(),
      'expireAt': expireAt.toIso8601String(),
    };

    if (notes != null && notes!.isNotEmpty) {
      map['notes'] = notes;
    }

    if (petName != null && petName!.isNotEmpty) {
      map['petName'] = petName;
    }

    if (petAlerts != null && petAlerts!.isNotEmpty) {
      map['petAlerts'] = petAlerts;
    }

    if (visitType != null && visitType!.isNotEmpty) {
      map['visitType'] = visitType;
    }

    if (partySize != null) {
      map['partySize'] = partySize;
    }

    return map;
  }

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
        status: AppointmentStatus.fromId(d['status'] as String?),
        createdAt: DateTime.parse(d['createdAt'] as String),
        expireAt: DateTime.parse(d['expireAt'] as String),
        notes: d['notes'] as String?,
        petName: d['petName'] as String?,
        petAlerts: (d['petAlerts'] as List?)?.cast<String>(),
        visitType: d['visitType'] as String?,
        partySize: d['partySize'] as int?,
      );
}
