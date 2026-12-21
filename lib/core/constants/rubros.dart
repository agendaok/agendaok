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

  /// Si los recursos de este rubro pueden tener horario propio.
  /// En gastronomía (mesas) es false: las mesas usan el horario del negocio.
  final bool resourceHasOwnSchedule;

  const RubroVocab({
    required this.cliente,
    required this.profesional,
    required this.profesionales,
    required this.resourceSingular,
    required this.resourcePlural,
    required this.resourceLabel,
    required this.agendamiento,
    this.resourceHasOwnSchedule = true,
  });

  static const _map = <Rubro, RubroVocab>{
    Rubro.salonBelleza: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Estilista',
      profesionales: 'Estilistas',
      resourceSingular: 'Añadir estilista',
      resourcePlural: 'Añadir estilistas',
      resourceLabel: 'estilista',
      agendamiento: 'Cita',
    ),
    Rubro.veterinaria: RubroVocab(
      cliente: 'Dueño',
      profesional: 'Veterinario',
      profesionales: 'Veterinarios',
      resourceSingular: 'Añadir veterinario',
      resourcePlural: 'Añadir veterinarios',
      resourceLabel: 'veterinario',
      agendamiento: 'Consulta',
    ),
    Rubro.salud: RubroVocab(
      cliente: 'Paciente',
      profesional: 'Profesional',
      profesionales: 'Profesionales',
      resourceSingular: 'Añadir profesional',
      resourcePlural: 'Añadir profesionales',
      resourceLabel: 'profesional',
      agendamiento: 'Consulta',
    ),
    Rubro.deporte: RubroVocab(
      cliente: 'Socio',
      profesional: 'Entrenador',
      profesionales: 'Entrenadores',
      resourceSingular: 'Añadir entrenador',
      resourcePlural: 'Añadir entrenadores',
      resourceLabel: 'entrenador',
      agendamiento: 'Clase',
    ),
    Rubro.comercio: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Vendedor',
      profesionales: 'Vendedores',
      resourceSingular: 'Añadir vendedor',
      resourcePlural: 'Añadir vendedores',
      resourceLabel: 'vendedor',
      agendamiento: 'Visita',
    ),
    Rubro.gastronomia: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Mesa',
      profesionales: 'Mesas',
      resourceSingular: 'Añadir mesa',
      resourcePlural: 'Añadir mesas',
      resourceLabel: 'mesa',
      agendamiento: 'Reserva',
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
    ),
    Rubro.otros: RubroVocab(
      cliente: 'Cliente',
      profesional: 'Profesional',
      profesionales: 'Profesionales',
      resourceSingular: 'Añadir recurso',
      resourcePlural: 'Añadir recursos',
      resourceLabel: 'recurso',
      agendamiento: 'Agendamiento',
    ),
  };

  static RubroVocab of(Rubro r) => _map[r]!;
}