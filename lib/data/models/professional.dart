import '../../core/scheduling/time_slot.dart';

class Professional {
  final String id;
  final String ownerUid;
  final String name;
  final bool active;

  /// null = usa el horario general del negocio.
  /// no-null = override por día (dayOfWeek 1..7 → lista de slots).
  final Map<int, List<TimeSlot>>? weeklySchedule;

  const Professional({
    this.id = '',
    required this.ownerUid,
    required this.name,
    this.active = true,
    this.weeklySchedule,
  });

  Professional copyWith({
    String? id,
    String? name,
    bool? active,
    Map<int, List<TimeSlot>>? weeklySchedule,
    bool clearSchedule = false,
  }) =>
      Professional(
        id: id ?? this.id,
        ownerUid: ownerUid,
        name: name ?? this.name,
        active: active ?? this.active,
        weeklySchedule: clearSchedule
            ? null
            : (weeklySchedule ?? this.weeklySchedule),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerUid': ownerUid,
        'name': name,
        'active': active,
        'weeklySchedule': weeklySchedule == null
            ? null
            : {
                for (final e in weeklySchedule!.entries)
                  e.key.toString():
                      e.value.map((s) => s.formatted).toList(),
              },
      };

  factory Professional.fromJson(Map<String, dynamic> d) {
    final raw = d['weeklySchedule'];
    Map<int, List<TimeSlot>>? schedule;
    if (raw is Map) {
      schedule = {};
      raw.forEach((k, v) {
        final day = int.tryParse(k.toString());
        if (day == null) return;
        schedule![day] =
            (v as List).map((e) => TimeSlot.parse(e as String)).toList();
      });
    }
    return Professional(
      id: d['id'] as String? ?? '',
      ownerUid: d['ownerUid'] as String? ?? '',
      name: d['name'] as String? ?? '',
      active: d['active'] as bool? ?? true,
      weeklySchedule: schedule,
    );
  }
}