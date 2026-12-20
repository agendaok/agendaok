enum AppointmentStatus {
  pending('pending', 'Pendiente'),
  confirmed('confirmed', 'Confirmado'),
  cancelled('cancelled', 'Cancelado'),
  done('done', 'Realizado');

  final String id;
  final String label;
  const AppointmentStatus(this.id, this.label);

  static AppointmentStatus fromId(String? id) => values
      .firstWhere((s) => s.id == id, orElse: () => AppointmentStatus.pending);

  /// Un slot está "ocupado" solo si está pendiente o confirmado.
  /// Cancelado y realizado NO bloquean el horario.
  bool get blocksSlot =>
      this == AppointmentStatus.pending || this == AppointmentStatus.confirmed;
}