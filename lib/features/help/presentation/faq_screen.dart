import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  static const List<_FaqSection> _sections = [
    _FaqSection(
      title: 'PRIMEROS PASOS',
      questions: [
        {
          'question': '¿Qué es AGENDA OK?',
          'answer':
              'AGENDA OK es un sistema para que tus clientes reserven turnos por su cuenta desde un link, mientras vos administrás todo desde el panel. Funciona en Android, iPhone (por navegador) y PC.',
        },
        {
          'question': '¿Cómo funciona la prueba gratuita?',
          'answer':
              'Al abrir la app por primera vez tenés 6 horas de prueba con todas las funciones disponibles. Los datos que cargues son de ejemplo y no se conservan al comprar. Cuando termina la prueba, la app se bloquea hasta que adquieras una cuenta.',
        },
        {
          'question': '¿Cómo compro AGENDA OK?',
          'answer':
              'Tocá el cronómetro arriba a la derecha (o el botón Comprar). Se abre WhatsApp con nuestro equipo. Te pasamos un PIN de compra para activar tu cuenta.',
        },
      ],
    ),
    _FaqSection(
      title: 'TU AGENDA',
      questions: [
        {
          'question': '¿Cómo creo un nuevo agendamiento?',
          'answer':
              'Desde el Dashboard tocá el botón + o Crear agendamiento. Completá los datos del cliente, elegí fecha, horario y (si tenés) profesional. La reserva se guarda confirmada.',
        },
        {
          'question': '¿Cómo configuro mis horarios?',
          'answer':
              'Entrá a Horarios. Elegí un rango (por ejemplo, de 10 a 19) y cada cuánto (30 min, 1 hora, etc.), y la app genera todos los turnos de una. También podés copiar el mismo horario a varios días.',
        },
        {
          'question': '¿Cómo agrego profesionales o recursos?',
          'answer':
              'Desde el menú hamburguesa tocá Añadir estilista (o mesa, veterinario, etc. según tu rubro). Cada profesional puede tener su propio horario o usar el del negocio.',
        },
        {
          'question': '¿Cómo confirmo o cancelo una reserva?',
          'answer':
              'Tocá la reserva en el Dashboard o en Agenda para ver el detalle. Ahí podés Confirmar, Cancelar o marcar como Realizado. Al confirmar o cancelar se abre WhatsApp con un mensaje listo para avisarle al cliente.',
        },
        {
          'question': '¿Puedo modificar una reserva?',
          'answer':
              'Sí. Abrí la reserva y tocá Editar. Podés cambiar cliente, servicio, fecha, horario o profesional. Si la reserva ya estaba confirmada y cambiás fecha u hora, la app te ofrece avisarle al cliente por WhatsApp.',
        },
      ],
    ),
    _FaqSection(
      title: 'LINK PÚBLICO',
      questions: [
        {
          'question': '¿Cómo comparto mi link de reservas?',
          'answer':
              'Desde el Dashboard tocá Copiar arriba a la derecha, o entrá a Mi link público en el menú. El link se copia al portapapeles. Compartilo por WhatsApp o donde quieras.',
        },
        {
          'question': '¿Qué ve mi cliente al entrar al link?',
          'answer':
              'Ve tu nombre, los días y horarios disponibles, y los profesionales (si tenés más de uno). Elige día, horario, escribe su nombre y WhatsApp, y confirma la reserva.',
        },
        {
          'question': '¿Qué pasa cuando un cliente reserva?',
          'answer':
              'La reserva entra como Pendiente en tu agenda. Te aparece en el Dashboard y en la sección Agenda. Vos la confirmás con un toque desde el detalle.',
        },
      ],
    ),
    _FaqSection(
      title: 'SOPORTE',
      questions: [
        {
          'question': '¿Puedo cambiar mi contraseña?',
          'answer':
              'Sí. Desde el menú hamburguesa → Cambiar contraseña. Te va a pedir la contraseña actual y la nueva.',
        },
        {
          'question': '¿Cómo contacto con soporte técnico?',
          'answer':
              'Desde el pie del Dashboard tocá Soporte técnico, o desde acá abajo con el botón Contactar soporte. Se abre WhatsApp con nuestro equipo.',
        },
      ],
    ),
  ];

  Future<void> _openSupport(BuildContext context) async {
    final uri = Uri.parse(
      'https://wa.me/${AppConstants.developerWhatsapp}'
      '?text=${Uri.encodeComponent('Hola, tengo una consulta sobre AGENDA OK.')}',
    );

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Preguntas frecuentes'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface
                    : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft(isDark),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.help_outline_rounded,
                      color: AppColors.accent,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '¿En qué podemos ayudarte?',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Respuestas a las consultas más habituales.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Secciones
            for (final section in _sections) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.label_important_outline_rounded,
                      size: 14,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      section.title,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              for (final item in section.questions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _FaqTile(
                    question: item['question']!,
                    answer: item['answer']!,
                  ),
                ),
              const SizedBox(height: 14),
            ],

            const SizedBox(height: 6),

            // CTA soporte
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.accentSoft(isDark),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    '¿No encontraste lo que buscabas?',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Nuestro equipo te responde por WhatsApp.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => _openSupport(context),
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 18,
                      ),
                      label: const Text('Contactar soporte'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqSection {
  final String title;
  final List<Map<String, String>> questions;

  const _FaqSection({
    required this.title,
    required this.questions,
  });
}

class _FaqTile extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqTile({
    required this.question,
    required this.answer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: AppColors.accent,
          collapsedIconColor: AppColors.accent,
          title: Text(
            question,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                answer,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  height: 1.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}