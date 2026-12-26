
import 'package:flutter/material.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  static const List<Map<String, String>> _questions = [
    {
      'question': '¿Cómo creo un nuevo agendamiento?',
      'answer':
          'Desde el Dashboard, tocá el botón de crear agendamiento. Completá los datos del cliente, seleccioná la fecha y el horario disponible y guardá la reserva.',
    },
    {
      'question': '¿Cómo configuro mis horarios?',
      'answer':
          'Ingresá a la sección de horarios para configurar los días y las horas en los que tu negocio estará disponible para recibir reservas.',
    },
    {
      'question': '¿Cómo agrego profesionales?',
      'answer':
          'Si tu rubro utiliza profesionales, ingresá a la sección de recursos o profesionales para registrar y administrar a los integrantes de tu negocio.',
    },
    {
      'question': '¿Cómo comparto mi enlace de reservas?',
      'answer':
          'Desde el Dashboard podés copiar tu enlace público y compartirlo con tus clientes por WhatsApp o cualquier otra aplicación.',
    },
    {
      'question': '¿Puedo modificar una reserva?',
      'answer':
          'Sí. Abrí el agendamiento correspondiente para consultar sus detalles y utilizar las opciones de edición disponibles.',
    },
    {
      'question': '¿Cómo contacto con soporte técnico?',
      'answer':
          'Desde el pie de pantalla del Dashboard, seleccioná Soporte técnico. Se abrirá WhatsApp para que puedas enviarnos tu consulta.',
    },
    {
      'question': '¿Cómo puedo adquirir AGENDA OK?',
      'answer':
          'Tocá el botón Comprar del modo de prueba para comunicarte directamente con nuestro equipo por WhatsApp.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preguntas frecuentes'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(
              Icons.help_outline_rounded,
              size: 42,
              color: colors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              '¿En qué podemos ayudarte?',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Encontrá respuestas a las consultas más habituales sobre AGENDA OK.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            ..._questions.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: colors.outlineVariant,
                  ),
                ),
                child: ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    16, 0, 16, 18,
                  ),
                  title: Text(
                    item['question']!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  iconColor: colors.primary,
                  collapsedIconColor: colors.onSurfaceVariant,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item['answer']!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '¿No encontraste lo que buscabas?',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Nuestro equipo puede ayudarte.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
