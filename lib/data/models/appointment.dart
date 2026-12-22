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
  final AppointmentStatus status;
  final DateTime createdAt;
  final DateTime expireAt;

  // Extras por rubro (todos opcionales)
  final String? notes;        // Salud (alertas para el profesional)
  final String? petName;      // Veterinaria
  final List<String>? petAlerts; // Veterinaria (multi-select)
  final String? visitType;    // Comercio (dropdown)
  final int? partySize;       // Gastronomía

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
    String? professionalId,
    String? notes,
    String? petName,
    List<String>? petAlerts,
    String? visitType,
    int? partySize,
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
        status: status ?? this.status,
        createdAt: createdAt,
        expireAt: expireAt,
        notes: notes ?? this.notes,
        petName: petName ?? this.petName,
        petAlerts: petAlerts ?? this.petAlerts,
        visitType: visitType ?? this.visitType,
        partySize: partySize ?? this.partySize,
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
    if (notes != null && notes!.isNotEmpty) map['notes'] = notes;
    if (petName != null && petName!.isNotEmpty) map['petName'] = petName;
    if (petAlerts != null && petAlerts!.isNotEmpty) {
      map['petAlerts'] = petAlerts;
    }
    if (visitType != null && visitType!.isNotEmpty) {
      map['visitType'] = visitType;
    }
    if (partySize != null) map['partySize'] = partySize;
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