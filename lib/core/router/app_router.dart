
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/appointment.dart';
import '../../data/models/professional.dart';
import '../../data/repositories/repositories.dart';
import '../../features/agenda/presentation/agenda_list_screen.dart';
import '../../features/appointments/presentation/appointment_detail_screen.dart';
import '../../features/appointments/presentation/new_appointment_screen.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/business/presentation/edit_business_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/help/presentation/faq_screen.dart';
import '../../features/legal/presentation/privacy_screen.dart';
import '../../features/legal/presentation/terms_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/public_booking/presentation/booking_success_screen.dart';
import '../../features/public_booking/presentation/public_booking_screen.dart';
import '../../features/resources/presentation/resource_form_screen.dart';
import '../../features/resources/presentation/resources_list_screen.dart';
import '../../features/schedule/presentation/day_slots_screen.dart';
import '../../features/schedule/presentation/schedule_screen.dart';
import '../../features/trial/presentation/locked_screen.dart';
import '../notifications/notification_service.dart';
import '../trial/trial_manager.dart';

bool get _hasFirebaseSession {
  try {
    if (Firebase.apps.isEmpty) return false;
    return FirebaseAuth.instance.currentUser != null;
  } catch (_) {
    return false;
  }
}

bool get _isAndroid {
  return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) async {
    final loc = state.uri.path;

    // Documentos legales disponibles sin iniciar sesión.
    if (loc == '/terms' || loc == '/privacy') {
      return null;
    }

    if (loc == '/b' || loc.startsWith('/b/')) {
      return null;
    }

    final logged = _hasFirebaseSession;

    if (!logged) {
      final trialExpired = await TrialManager.isExpired();

      if (trialExpired) {
        if (loc == '/locked' || loc == '/login') return null;
        return '/locked';
      }

      final user = await Repositories.user().get();

      if (loc == '/') {
        return user == null ? '/onboarding' : '/dashboard';
      }

      if (user == null) {
        if (loc == '/onboarding' ||
            loc == '/locked' ||
            loc == '/login') {
          return null;
        }
        return '/onboarding';
      }

      final needsOnboarding = !user.rubroSet || user.businessName.isEmpty;

      if (needsOnboarding) {
        return loc == '/onboarding' ? null : '/onboarding';
      }

      if (loc == '/onboarding') return '/dashboard';

      return null;
    }

    final user = await Repositories.user().get();

    // Sesión de Firebase Auth existe pero no hay documento en Firestore.
    if (user == null) {
      if (_isAndroid) {
        try {
          await NotificationService.unregister();
        } catch (e) {
          debugPrint('Error cancelando notificaciones: $e');
        }
      }

      await FirebaseAuth.instance.signOut();
      await Repositories.user().clear();
      return '/login';
    }

    // Registrar las revisiones periódicas para la cuenta autenticada.
    if (_isAndroid) {
      try {
        final uid = FirebaseAuth.instance.currentUser?.uid;

        if (uid != null && uid.isNotEmpty) {
          await NotificationService.registerForUser(uid);
        }
      } catch (e) {
        debugPrint('Error registrando revisiones: $e');
      }
    }

    final needsOnboarding = !user.rubroSet || user.businessName.isEmpty;

    if (needsOnboarding) {
      return loc == '/onboarding' ? null : '/onboarding';
    }

    if (loc == '/onboarding' ||
        loc == '/' ||
        loc == '/login' ||
        loc == '/locked') {
      return '/dashboard';
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const SizedBox.shrink(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (_, __) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (_, __) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/faq',
      builder: (_, __) => const FaqScreen(),
    ),
    GoRoute(
      path: '/terms',
      builder: (_, __) => const TermsScreen(),
    ),
    GoRoute(
      path: '/privacy',
      builder: (_, __) => const PrivacyScreen(),
    ),
    GoRoute(
      path: '/locked',
      builder: (_, __) => const LockedScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (_, __) => const LoginScreen(),
    ),
    GoRoute(
      path: '/change-password',
      builder: (_, __) => const ChangePasswordScreen(),
    ),
    GoRoute(
      path: '/new-appointment',
      builder: (_, state) {
        final appointment = state.extra is Appointment
            ? state.extra as Appointment
            : null;

        return NewAppointmentScreen(
          appointment: appointment,
        );
      },
    ),
    GoRoute(
      path: '/appointment',
      builder: (_, state) {
        final appointment = state.extra is Appointment
            ? state.extra as Appointment
            : null;

        return AppointmentDetailScreen(
          appointment: appointment,
        );
      },
    ),
    GoRoute(
      path: '/agenda',
      builder: (_, __) => const AgendaListScreen(),
    ),
    GoRoute(
      path: '/resources',
      builder: (_, __) => const ResourcesListScreen(),
    ),
    GoRoute(
      path: '/resources/form',
      builder: (_, state) {
        final resource = state.extra is Professional
            ? state.extra as Professional
            : null;

        return ResourceFormScreen(
          resource: resource,
        );
      },
    ),
    GoRoute(
      path: '/schedule',
      builder: (_, state) {
        final pro = state.extra is Professional
            ? state.extra as Professional
            : null;

        return ScheduleScreen(
          professional: pro,
        );
      },
    ),
    GoRoute(
      path: '/schedule/day',
      builder: (_, state) {
        if (state.extra is DayScheduleArgs) {
          final args = state.extra as DayScheduleArgs;

          return DaySlotsScreen(
            dayOfWeek: args.dayOfWeek,
            professional: args.professional,
          );
        }

        final day = state.extra is int ? state.extra as int : 1;

        return DaySlotsScreen(
          dayOfWeek: day,
        );
      },
    ),
    GoRoute(
      path: '/business',
      builder: (_, __) => const EditBusinessScreen(),
    ),
    GoRoute(
      path: '/b/:uid',
      builder: (_, state) {
        final uid = state.pathParameters['uid'] ?? '';

        return PublicBookingScreen(
          ownerUid: uid,
        );
      },
    ),
    GoRoute(
      path: '/b/:uid/success',
      builder: (_, state) {
        final appointment = state.extra is Appointment
            ? state.extra as Appointment
            : null;

        final uid = state.pathParameters['uid'] ?? '';

        return BookingSuccessScreen(
          appointment: appointment,
          ownerUid: uid,
        );
      },
    ),
  ],
);
