enum Rubro {
  salonBelleza('salon_belleza', 'Salón de belleza / Barbería'),
  veterinaria('veterinaria', 'Veterinaria'),
  salud('salud', 'Salud'),
  deporte('deporte', 'Deporte y gimnasio'),
  comercio('comercio', 'Comercio'),
  gastronomia('gastronomia', 'Gastronomía y eventos'),
  servicios('servicios', 'Servicios'),
  otros('otros', 'Otros');

  final String id;
  final String label;
  const Rubro(this.id, this.label);

  static Rubro fromId(String? id) =>
      values.firstWhere((r) => r.id == id, orElse: () => Rubro.otros);

  RubroVocab get vocab => RubroVocab.of(this);
}

class RubroVocab {
  final String cliente;
  final String profesional;
  final String profesionales;
  final String resourceSingular;
  final String resourcePlural;
  final String resourceLabel;
  final String agendamiento;
  final String agendamientoAction;
  final bool resourceHasOwnSchedule;

  // Servicio / motivo
  final String serviceLabel;
  final String serviceHint;
  final bool serviceRequired;

  // Extras
  final bool showPetInfo;
  final bool showVisitType;
  final bool showPartySize;
  final bool showNotes;

  final String notesLabel;
  final String notesHint;

  final List<String> visitTypeOptions;
  final List<String> petAlertOptions;

  const RubroVocab({
    required this.cliente,
    required this.profesional,
    required this.profesionales,
    required this.resourceSingular,
    required this.resourcePlural,
    required this.resourceLabel,
    required this.agendamiento,
    required this.agendamientoAction,
    this.resourceHasOwnSchedule = true,
    required this.serviceLabel,
    required this.serviceHint,
    this.serviceRequired = false,
    this.showPetInfo = false,
    this.showVisitType = false,
    this.showPartySize = false,
    this.showNotes = false,
    this.notesLabel = 'Notas',
    this.notesHint = '',
    this.visitTypeOptions = const [],
    this.petAlertOptions = const [],
  });

  static const _map = <Rubro, RubroVocab>{
    Rubro.salonBelleza: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Estilista',
      profesionales: 'Estilistas',
      resourceSingular: 'Añadir estilista',
      resourcePlural: 'Añadir estilistas',
      resourceLabel: 'estilista',
      agendamiento: 'Agendamiento',
      agendamientoAction: 'Nuevo agendamiento',
      serviceLabel: 'Servicio',
      serviceHint: 'Ej: Corte de pelo',
    ),
    Rubro.veterinaria: RubroVocab(
      cliente: 'Dueño',
      profesional: 'Profesional',
      profesionales: 'Profesionales',
      resourceSingular: 'Añadir profesional',
      resourcePlural: 'Añadir profesionales',
      resourceLabel: 'profesional',
      agendamiento: 'Consulta',
      agendamientoAction: 'Nueva consulta',
      serviceLabel: 'Servicio',
      serviceHint: 'Ej: Vacuna, Control',
      showPetInfo: true,
      petAlertOptions: [
        'Alérgico',
        'Miedo / Ansioso',
        'Bravo / Agresivo',
        'Cachorro / Joven',
        'Geriátrico / Senior',
        'Enfermo / Post-operatorio',
      ],
    ),
    Rubro.salud: RubroVocab(
      cliente: 'Paciente',
      profesional: 'Profesional',
      profesionales: 'Profesionales',
      resourceSingular: 'Añadir profesional',
      resourcePlural: 'Añadir profesionales',
      resourceLabel: 'profesional',
      agendamiento: 'Consulta',
      agendamientoAction: 'Nueva consulta',
      serviceLabel: 'Motivo de consulta',
      serviceHint: 'Ej: Dolor de cabeza',
      serviceRequired: true,
      showNotes: true,
      notesLabel: 'Alertas para el profesional',
      notesHint: 'Ej: Alergias, medicación, viene con acompañante',
    ),
    Rubro.deporte: RubroVocab(
      cliente: 'Socio',
      profesional: 'Recurso',
      profesionales: 'Recursos',
      resourceSingular: 'Añadir recurso',
      resourcePlural: 'Añadir recursos',
      resourceLabel: 'recurso',
      agendamiento: 'Agendamiento',
      agendamientoAction: 'Nuevo agendamiento',
      serviceLabel: 'Servicio',
      serviceHint: 'Ej: Clase de spinning',
    ),
    Rubro.comercio: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Vendedor',
      profesionales: 'Vendedores',
      resourceSingular: 'Añadir vendedor',
      resourcePlural: 'Añadir vendedores',
      resourceLabel: 'vendedor',
      agendamiento: 'Visita',
      agendamientoAction: 'Nueva visita',
      serviceLabel: 'Motivo de agendamiento',
      serviceHint: 'Ej: Consultar por talle',
      showVisitType: true,
      visitTypeOptions: [
        'Compra / Asesoría',
        'Retiro de pedido',
        'Cambio / Devolución',
        'Consulta general',
      ],
    ),
    Rubro.gastronomia: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Recurso',
      profesionales: 'Recursos',
      resourceSingular: 'Añadir recurso',
      resourcePlural: 'Añadir recursos',
      resourceLabel: 'recurso',
      agendamiento: 'Reserva',
      agendamientoAction: 'Nueva reserva',
      serviceLabel: 'Ocasión',
      serviceHint: 'Ej: Cumpleaños, Aniversario',
      showPartySize: true,
      resourceHasOwnSchedule: false,
    ),
    Rubro.servicios: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Técnico',
      profesionales: 'Técnicos',
      resourceSingular: 'Añadir técnico',
      resourcePlural: 'Añadir técnicos',
      resourceLabel: 'técnico',
      agendamiento: 'Servicio',
      agendamientoAction: 'Nuevo servicio',
      serviceLabel: 'Servicio',
      serviceHint: 'Ej: Instalación eléctrica',
    ),
    Rubro.otros: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Profesional',
      profesionales: 'Profesionales',
      resourceSingular: 'Añadir recurso',
      resourcePlural: 'Añadir recursos',
      resourceLabel: 'recurso',
      agendamiento: 'Agendamiento',
      agendamientoAction: 'Nuevo agendamiento',
      serviceLabel: 'Servicio',
      serviceHint: 'Ej: Detalle',
    ),
  };

  static RubroVocab of(Rubro r) => _map[r]!;
}