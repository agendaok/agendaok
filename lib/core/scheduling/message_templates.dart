
import '../../data/models/appointment_status.dart';

class MessageTemplates {
  static String forStatus({
    required AppointmentStatus status,
    required String clientName,
    required String businessName,
    required String dateFormatted,
    required String timeFormatted,
    String? serviceName,
  }) {
    final servicio = (serviceName != null && serviceName.isNotEmpty)
        ? ' para $serviceName'
        : '';

    switch (status) {
      case AppointmentStatus.pending:
        return 'Hola $clientName, te escribo de $businessName. '
            'Recibimos tu solicitud$servicio el $dateFormatted a las $timeFormatted. '
            '¿Me confirmás si te queda bien?';

      case AppointmentStatus.confirmed:
        return 'Hola $clientName, ¡tu turno en $businessName está confirmado! '
            'Te esperamos el $dateFormatted a las $timeFormatted$servicio.';

      case AppointmentStatus.cancelled:
        return 'Hola $clientName, tu turno$servicio del $dateFormatted a las $timeFormatted '
            'fue cancelado. Si querés reprogramar, respondé este mensaje.';

      case AppointmentStatus.done:
        return 'Hola $clientName, ¡gracias por venir a $businessName!';
    }
  }

  static String forRescheduled({
    required String clientName,
    required String businessName,
    required String dateFormatted,
    required String timeFormatted,
    String? serviceName,
  }) {
    final servicio = (serviceName != null && serviceName.isNotEmpty)
        ? ' para $serviceName'
        : '';

    return 'Hola $clientName, te escribimos de $businessName. '
        'Tu turno$servicio fue reprogramado. '
        'La nueva fecha es $dateFormatted a las $timeFormatted. '
        '¡Te esperamos!';
  }
}
