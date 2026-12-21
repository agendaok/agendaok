import '../../core/constants/rubros.dart';
import '../../core/scheduling/time_slot.dart';

class AppUser {
  final String uid;
  final String username;
  final Rubro rubro;
  final bool rubroSet;
  final String businessName;
  final String whatsapp;
  final bool slotsEnabled;
  final bool professionalsEnabled;
  final Map<int, List<TimeSlot>> weeklySchedule;

  const AppUser({
    required this.uid,
    required this.username,
    required this.rubro,
    this.rubroSet = false,
    this.businessName = '',
    this.whatsapp = '',
    this.slotsEnabled = false,
    this.professionalsEnabled = false,
    this.weeklySchedule = const {},
  });

  AppUser copyWith({
    String? username,
    Rubro? rubro,
    bool? rubroSet,
    String? businessName,
    String? whatsapp,
    bool? slotsEnabled,
    bool? professionalsEnabled,
    Map<int, List<TimeSlot>>? weeklySchedule,
  }) =>
      AppUser(
        uid: uid,
        username: username ?? this.username,
        rubro: rubro ?? this.rubro,
        rubroSet: rubroSet ?? this.rubroSet,
        businessName: businessName ?? this.businessName,
        whatsapp: whatsapp ?? this.whatsapp,
        slotsEnabled: slotsEnabled ?? this.slotsEnabled,
        professionalsEnabled:
            professionalsEnabled ?? this.professionalsEnabled,
        weeklySchedule: weeklySchedule ?? this.weeklySchedule,
      );

  List<TimeSlot> slotsForDay(int dayOfWeek) =>
      weeklySchedule[dayOfWeek] ?? const [];

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'username': username,
        'rubro': rubro.id,
        'rubroSet': rubroSet,
        'businessName': businessName,
        'whatsapp': whatsapp,
        'slotsEnabled': slotsEnabled,
        'professionalsEnabled': professionalsEnabled,
        'weeklySchedule': {
          for (final e in weeklySchedule.entries)
            e.key.toString(): e.value.map((s) => s.formatted).toList(),
        },
      };

  factory AppUser.fromJson(Map<String, dynamic> d) {
    final raw = (d['weeklySchedule'] as Map<String, dynamic>?) ?? {};
    final schedule = <int, List<TimeSlot>>{};
    raw.forEach((k, v) {
      schedule[int.parse(k)] =
          (v as List).map((e) => TimeSlot.parse(e as String)).toList();
    });
    return AppUser(
      uid: d['uid'] as String? ?? '',
      username: d['username'] as String? ?? '',
      rubro: Rubro.fromId(d['rubro'] as String?),
      // Si no hay rubroSet guardado, inferimos: si tiene rubro como string,
      // significa que lo eligió en algún momento. Si es null (Firebase nuevo),
      // todavía no eligió.
      rubroSet: d['rubroSet'] as bool? ?? (d['rubro'] is String),
      businessName: d['businessName'] as String? ?? '',
      whatsapp: d['whatsapp'] as String? ?? '',
      slotsEnabled: d['slotsEnabled'] as bool? ?? false,
      professionalsEnabled: d['professionalsEnabled'] as bool? ?? false,
      weeklySchedule: schedule,
    );
  }
}