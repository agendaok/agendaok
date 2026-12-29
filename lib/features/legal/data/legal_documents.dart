
class LegalSection {
  final String title;
  final String content;

  const LegalSection({
    required this.title,
    required this.content,
  });
}

class LegalDocument {
  final String title;
  final String subtitle;
  final String version;
  final String updatedAt;
  final List<LegalSection> sections;

  const LegalDocument({
    required this.title,
    required this.subtitle,
    required this.version,
    required this.updatedAt,
    required this.sections,
  });
}

class LegalDocuments {
  LegalDocuments._();

  static const String version = '1.0';
  static const String updatedAt = '29 de diciembre de 2026';

  static const terms = LegalDocument(
    title: 'Términos y Condiciones',
    subtitle: 'Condiciones de uso de la plataforma AgendaOK',
    version: version,
    updatedAt: updatedAt,
    sections: [
      LegalSection(
        title: '1. Identificación y aceptación',
        content: '''
AgendaOK es una plataforma de gestión de agendamientos ofrecida bajo el nombre comercial JPLABS.

Estos Términos y Condiciones regulan el acceso y uso de AgendaOK, incluyendo sus aplicaciones, herramientas de administración y páginas públicas de reservas.

Al marcar la casilla de aceptación y continuar con el acceso o registro, el usuario manifiesta que ha leído y acepta estas condiciones.

Si no está de acuerdo, deberá abstenerse de utilizar la plataforma.

La aceptación es requerida tanto para iniciar sesión como para crear una cuenta.
''',
      ),
      LegalSection(
        title: '2. Definiciones',
        content: '''
A efectos de este documento:

• AgendaOK: plataforma de gestión de agendamientos.
• JPLABS: nombre comercial bajo el cual se ofrece AgendaOK.
• Usuario administrador: persona que crea y administra una cuenta de negocio.
• Negocio: establecimiento o actividad que utiliza AgendaOK para organizar sus agendamientos.
• Cliente: persona que solicita un turno o reserva mediante un enlace público.
• Profesional o recurso: persona, espacio o elemento que puede asignarse a un agendamiento.
• Reserva o agendamiento: registro de una solicitud o turno dentro de la plataforma.
• PIN de compra: código utilizado para habilitar la creación de una cuenta nueva.
''',
      ),
      LegalSection(
        title: '3. Descripción del servicio',
        content: '''
AgendaOK proporciona herramientas digitales para organizar y administrar agendamientos.

Según la configuración y el rubro seleccionado, la plataforma puede permitir:

• Registrar y administrar clientes.
• Crear, consultar, modificar y organizar agendamientos.
• Administrar profesionales o recursos.
• Configurar horarios y disponibilidad.
• Publicar enlaces para recibir solicitudes de reservas.
• Consultar información relacionada con la actividad del negocio.
• Utilizar herramientas de configuración y administración.

Las funciones disponibles pueden variar según el rubro y la versión de la plataforma.

AgendaOK es una herramienta de organización. No constituye por sí misma un servicio médico, veterinario, financiero, comercial ni profesional.
''',
      ),
      LegalSection(
        title: '4. Registro y cuentas',
        content: '''
Para utilizar las funciones administrativas, el usuario deberá disponer de una cuenta.

El usuario se compromete a proporcionar información correcta y a mantener la confidencialidad de sus credenciales.

Cada usuario es responsable de las actividades realizadas mediante su cuenta y de proteger su contraseña y cualquier otro mecanismo de acceso.

No deberá compartir sus credenciales con personas no autorizadas.

JPLABS podrá restringir el acceso cuando existan indicios razonables de uso fraudulento, accesos no autorizados o incumplimiento de estas condiciones.
''',
      ),
      LegalSection(
        title: '5. PIN de compra y habilitación de cuentas',
        content: '''
La creación de una cuenta nueva puede requerir un PIN de compra válido.

Cada PIN está sujeto a las condiciones de habilitación establecidas por JPLABS.

Un PIN utilizado no podrá volver a utilizarse si el sistema lo identifica como consumido.

El usuario es responsable de mantener la confidencialidad del PIN recibido.

La validación del PIN permite continuar con el proceso de creación de cuenta, pero no garantiza que todas las funciones estén disponibles si existen otros requisitos pendientes.
''',
      ),
      LegalSection(
        title: '6. Prueba gratuita y condiciones comerciales',
        content: '''
AgendaOK puede ofrecer períodos de prueba gratuita u otras modalidades de acceso promocional.

La duración, condiciones y disponibilidad de cada prueba serán las comunicadas al usuario al momento de acceder a ella.

El período de prueba no implica una promesa de gratuidad permanente ni la obligación de mantener indefinidamente una modalidad promocional.

Cuando una modalidad de acceso expire, algunas funciones podrán quedar restringidas hasta que el usuario regularice las condiciones comerciales correspondientes.

Los precios, planes, métodos de pago y condiciones de contratación deberán comunicarse de manera clara antes de cualquier compra.
''',
      ),
      LegalSection(
        title: '7. Obligaciones del usuario administrador',
        content: '''
El usuario administrador se compromete a:

• Utilizar AgendaOK de forma lícita.
• Proporcionar información veraz sobre su negocio.
• Administrar correctamente sus profesionales, recursos y horarios.
• Mantener actualizados los datos necesarios para la gestión de reservas.
• No utilizar la plataforma para actividades fraudulentas o ilegales.
• No intentar acceder a cuentas o información de terceros sin autorización.
• No interferir con el funcionamiento, disponibilidad o seguridad de la plataforma.
• Respetar los derechos de sus clientes y de otras personas.
''',
      ),
      LegalSection(
        title: '8. Responsabilidades sobre clientes y reservas',
        content: '''
El negocio que utiliza AgendaOK es responsable de la relación comercial o profesional que mantiene con sus clientes.

El negocio deberá verificar la información de sus reservas, horarios, disponibilidad y condiciones de atención.

La existencia de una solicitud de reserva no debe interpretarse automáticamente como garantía de que el negocio prestará el servicio solicitado.

El negocio es responsable de comunicar a sus clientes las condiciones particulares de atención, cancelación, reprogramación y prestación de sus servicios.

JPLABS no participa directamente en la prestación de los servicios ofrecidos por los negocios que utilizan la plataforma.
''',
      ),
      LegalSection(
        title: '9. Profesionales y recursos',
        content: '''
AgendaOK permite administrar profesionales o recursos que pueden asignarse a los agendamientos.

El usuario administrador es responsable de configurar correctamente estos elementos, sus horarios y su disponibilidad.

La asignación de un recurso no implica que JPLABS sea responsable de la conducta, capacidad profesional, disponibilidad física o calidad del servicio prestado por esa persona o espacio.
''',
      ),
      LegalSection(
        title: '10. Enlaces públicos de reservas',
        content: '''
Los negocios pueden disponer de enlaces públicos para que sus clientes consulten información y soliciten agendamientos.

El negocio es responsable de la información que publica y de mantenerla actualizada.

Los clientes deberán proporcionar información correcta y utilizar el enlace de manera legítima.

No está permitido utilizar los enlaces para generar solicitudes falsas, automatizadas, abusivas o destinadas a perjudicar el funcionamiento del servicio.
''',
      ),
      LegalSection(
        title: '11. Uso prohibido',
        content: '''
Queda prohibido:

• Utilizar AgendaOK para actividades ilícitas.
• Suplantar la identidad de otras personas o negocios.
• Introducir código malicioso o intentar vulnerar la seguridad.
• Acceder a información sin autorización.
• Manipular los mecanismos de disponibilidad o reservas.
• Realizar ataques, pruebas destructivas o acciones que afecten a otros usuarios.
• Utilizar la plataforma para distribuir contenido ilegal, engañoso o abusivo.
''',
      ),
      LegalSection(
        title: '12. Disponibilidad y mantenimiento',
        content: '''
JPLABS procurará mantener AgendaOK disponible y funcionando correctamente.

Sin embargo, el servicio puede experimentar interrupciones por mantenimiento, actualizaciones, fallas técnicas, problemas de conectividad, servicios de terceros o circunstancias fuera del control razonable de JPLABS.

No se garantiza que el servicio esté disponible de forma ininterrumpida ni que esté libre de errores en todo momento.

Cuando sea posible, se procurará reducir las interrupciones y restablecer el funcionamiento normal.
''',
      ),
      LegalSection(
        title: '13. Servicios de terceros',
        content: '''
AgendaOK utiliza infraestructura y servicios tecnológicos de terceros para determinadas funciones.

La disponibilidad de algunas características puede depender de esos proveedores.

El uso de servicios externos puede estar sujeto a sus propios términos y políticas.

JPLABS no controla las políticas, cambios o interrupciones que dependan exclusivamente de proveedores externos.
''',
      ),
      LegalSection(
        title: '14. Propiedad intelectual',
        content: '''
La plataforma AgendaOK, su diseño, identidad visual, estructura, elementos gráficos, código y materiales propios están protegidos por las normas aplicables de propiedad intelectual.

El acceso a la plataforma no transfiere al usuario la propiedad del software ni concede derechos distintos de los necesarios para utilizarlo conforme a estos términos.

El usuario conserva los derechos que correspondan sobre la información y los contenidos que incorpora legítimamente a la plataforma.
''',
      ),
      LegalSection(
        title: '15. Suspensión y finalización del acceso',
        content: '''
JPLABS podrá suspender o restringir el acceso a AgendaOK cuando resulte necesario por motivos de seguridad, fraude, uso abusivo, incumplimiento de estas condiciones o exigencias legales.

Cuando corresponda y sea razonablemente posible, se procurará informar al usuario sobre la medida adoptada.

El usuario podrá dejar de utilizar la plataforma en cualquier momento.

La suspensión o finalización del acceso no elimina las obligaciones que por su naturaleza deban continuar vigentes.
''',
      ),
      LegalSection(
        title: '16. Limitación de responsabilidad',
        content: '''
AgendaOK es una herramienta tecnológica de organización.

JPLABS no garantiza resultados comerciales, cantidad de reservas, ingresos, captación de clientes ni resultados derivados del uso de la plataforma.

JPLABS no será responsable por decisiones comerciales o profesionales tomadas por los negocios, información incorrecta introducida por usuarios, incumplimientos entre negocios y clientes o hechos atribuibles exclusivamente a terceros.

Esta disposición no pretende excluir responsabilidades que no puedan limitarse conforme a la legislación aplicable.
''',
      ),
      LegalSection(
        title: '17. Modificaciones del servicio y de estos términos',
        content: '''
JPLABS podrá actualizar funciones, características y condiciones de AgendaOK.

Los presentes términos también podrán modificarse cuando resulte necesario por cambios tecnológicos, comerciales o legales.

La versión vigente estará disponible para consulta dentro de la plataforma.

Cuando una modificación requiera una nueva aceptación, se solicitará al usuario antes de continuar utilizando el servicio.
''',
      ),
      LegalSection(
        title: '18. Legislación aplicable',
        content: '''
Estos términos se interpretarán conforme a las leyes de la República del Paraguay, sin perjuicio de las normas imperativas que resulten aplicables.

Cualquier controversia será tratada ante las autoridades competentes conforme a la legislación vigente.
''',
      ),
      LegalSection(
        title: '19. Contacto y consultas',
        content: '''
Para consultas relacionadas con AgendaOK, sus condiciones de uso o el funcionamiento de la plataforma, el usuario podrá utilizar los canales de contacto y soporte que se encuentren habilitados dentro del servicio.

JPLABS no incorpora en este documento datos de contacto, domicilios ni identificadores registrales que no hayan sido expresamente confirmados.
''',
      ),
    ],
  );

  static const privacy = LegalDocument(
    title: 'Política de Privacidad',
    subtitle: 'Información sobre el tratamiento de datos en AgendaOK',
    version: version,
    updatedAt: updatedAt,
    sections: [
      LegalSection(
        title: '1. Introducción',
        content: '''
Esta Política de Privacidad explica cómo AgendaOK, ofrecido bajo el nombre comercial JPLABS, puede tratar información relacionada con el uso de la plataforma.

Su finalidad es informar a los usuarios administradores y a las personas que utilizan los enlaces públicos de reservas sobre las categorías de información involucradas y los usos previstos.

Esta política deberá interpretarse junto con los Términos y Condiciones de AgendaOK.
''',
      ),
      LegalSection(
        title: '2. Responsable y alcance',
        content: '''
AgendaOK es ofrecido bajo el nombre comercial JPLABS.

La plataforma puede involucrar información de dos grupos principales:

• Usuarios administradores que crean y gestionan cuentas de negocio.
• Clientes que proporcionan información al solicitar reservas mediante enlaces públicos.

El negocio que utiliza AgendaOK también puede determinar los fines y medios de tratamiento de la información de sus propios clientes, de acuerdo con la relación que mantiene con ellos y la legislación aplicable.
''',
      ),
      LegalSection(
        title: '3. Categorías de información',
        content: '''
Según las funciones utilizadas, AgendaOK puede tratar categorías de información como:

Información de cuenta:
• Nombre de usuario.
• Identificador de cuenta.
• Credenciales de autenticación gestionadas por el proveedor de autenticación.

Información del negocio:
• Nombre comercial.
• Rubro o actividad.
• Número de contacto o WhatsApp.
• Configuración de horarios y disponibilidad.

Información de profesionales y recursos:
• Nombres.
• Identificadores internos.
• Estado de actividad.
• Configuraciones de horarios.

Información de agendamientos:
• Datos proporcionados por el cliente.
• Fecha y horario solicitado.
• Profesional o recurso asignado.
• Estado de la reserva.
• Notas o información adicional ingresada.

Información técnica:
• Datos necesarios para el funcionamiento, seguridad y control de solicitudes de la plataforma.

La información concreta dependerá de las funciones que utilice cada negocio y de los datos que sus usuarios proporcionen.
''',
      ),
      LegalSection(
        title: '4. Finalidades del tratamiento',
        content: '''
La información podrá utilizarse para:

• Crear y administrar cuentas.
• Autenticar usuarios.
• Habilitar el acceso a las funciones correspondientes.
• Organizar y gestionar agendamientos.
• Consultar disponibilidad de horarios.
• Administrar profesionales y recursos.
• Permitir que los clientes soliciten reservas.
• Mantener la seguridad y funcionamiento de la plataforma.
• Prevenir usos abusivos o fraudulentos.
• Atender consultas y solicitudes relacionadas con el servicio.
• Cumplir obligaciones legales cuando corresponda.
''',
      ),
      LegalSection(
        title: '5. Información proporcionada por clientes',
        content: '''
Cuando una persona utiliza un enlace público de reservas, puede proporcionar información necesaria para identificar la solicitud y organizar la atención.

El negocio que recibe la reserva es responsable de utilizar esa información de manera adecuada y únicamente para fines legítimos relacionados con su actividad.

Los clientes deberán evitar incluir información innecesaria o excesivamente sensible en campos de texto libre.

En rubros como salud y veterinaria pueden existir notas relacionadas con circunstancias personales, animales o atención profesional. El negocio deberá evaluar cuidadosamente qué información solicita y cómo la utiliza.
''',
      ),
      LegalSection(
        title: '6. Infraestructura y proveedores tecnológicos',
        content: '''
AgendaOK utiliza servicios tecnológicos de terceros para determinadas funciones.

Entre las tecnologías utilizadas por la plataforma se encuentran Firebase Authentication y Cloud Firestore.

Estos servicios pueden intervenir en la autenticación, almacenamiento y sincronización de información necesaria para el funcionamiento de AgendaOK.

Los proveedores externos pueden tratar información conforme a sus propias condiciones y políticas.

Esta política no afirma que todos los datos permanezcan exclusivamente en Paraguay ni que no existan transferencias internacionales. La ubicación y condiciones concretas deben verificarse según la configuración y los proveedores utilizados.
''',
      ),
      LegalSection(
        title: '7. Comunicación de información',
        content: '''
La información podrá ser accesible para el negocio que administra la cuenta cuando resulte necesaria para gestionar sus agendamientos.

Determinada información puede estar disponible mediante los enlaces públicos de reservas para permitir consultar el negocio, sus profesionales, horarios o disponibilidad.

Los datos que se muestran públicamente dependerán de la configuración y funcionamiento de la plataforma.

JPLABS no debe interpretarse como destinatario de toda la información personal que los negocios incorporan a sus registros, ni como participante de las relaciones comerciales entre negocios y clientes.
''',
      ),
      LegalSection(
        title: '8. Conservación de la información',
        content: '''
La información podrá conservarse mientras resulte necesaria para el funcionamiento de la cuenta, la gestión de reservas, la seguridad del servicio o el cumplimiento de obligaciones aplicables.

Los períodos concretos de conservación pueden depender de la configuración de la plataforma, los servicios externos y las decisiones del negocio que administra los datos.

Esta política no establece un plazo exacto de eliminación que no haya sido técnicamente verificado.
''',
      ),
      LegalSection(
        title: '9. Seguridad',
        content: '''
JPLABS procura utilizar mecanismos técnicos y organizativos destinados a proteger la información tratada mediante AgendaOK.

Sin embargo, ningún sistema conectado a internet puede garantizar seguridad absoluta.

Los usuarios también deben proteger sus credenciales, utilizar contraseñas seguras y evitar compartir información de acceso.

El negocio es responsable de controlar quién tiene acceso a sus cuentas y a la información de sus clientes.
''',
      ),
      LegalSection(
        title: '10. Derechos de las personas',
        content: '''
Las personas podrán ejercer los derechos que les reconozca la legislación aplicable en materia de protección de datos personales.

Según corresponda, estos derechos pueden incluir solicitar información sobre sus datos, acceder a ellos, pedir su corrección o actualización y solicitar su eliminación cuando legalmente proceda.

Los clientes que hayan proporcionado información a un negocio podrán dirigir sus solicitudes al negocio responsable de la atención y gestión de esa información.

Las solicitudes relacionadas con información administrada directamente por JPLABS podrán realizarse mediante los canales de soporte habilitados para AgendaOK.
''',
      ),
      LegalSection(
        title: '11. Menores de edad',
        content: '''
AgendaOK está destinada a la gestión de actividades comerciales y profesionales.

Los negocios deberán actuar con especial cuidado cuando soliciten o registren información de menores de edad.

Cuando corresponda, deberán obtener las autorizaciones necesarias de sus representantes legales y cumplir las disposiciones aplicables.
''',
      ),
      LegalSection(
        title: '12. Actualizaciones de esta política',
        content: '''
JPLABS podrá actualizar esta Política de Privacidad cuando resulte necesario por cambios en AgendaOK, en sus funcionalidades, en los servicios utilizados o en la legislación aplicable.

La versión vigente estará disponible dentro de la plataforma.
''',
      ),
      LegalSection(
        title: '13. Legislación aplicable',
        content: '''
Esta Política de Privacidad se interpretará conforme a la legislación aplicable de la República del Paraguay, sin perjuicio de las normas que correspondan según cada situación.
''',
      ),
      LegalSection(
        title: '14. Consultas',
        content: '''
Las consultas relacionadas con esta Política de Privacidad o con el tratamiento de información administrada directamente por JPLABS podrán realizarse mediante los canales de soporte habilitados para AgendaOK.
''',
      ),
    ],
  );
}
