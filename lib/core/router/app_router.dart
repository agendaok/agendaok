import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/appointment.dart';
import '../../data/models/professional.dart';
import '../../data/repositories/repositories.dart';
import '../../features/agenda/presentation/agenda_list_screen.dart';
import '../../features/appointments/presentation/appointment_detail_screen.dart';
import '../../features/appointments/presentation/new_appointment_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/business/presentation/edit_business_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/public_booking/presentation/booking_success_screen.dart';
import '../../features/public_booking/presentation/public_booking_screen.dart';
import '../../features/resources/presentation/resource_form_screen.dart';
import '../../features/resources/presentation/resources_list_screen.dart';
import '../../features/schedule/presentation/day_slots_screen.dart';
import '../../features/schedule/presentation/schedule_screen.dart';
import '../../features/trial/presentation/locked_screen.dart';
import '../trial/trial_manager.dart';

bool get _hasFirebaseSession {
  try {
    if (Firebase.apps.isEmpty) return false;
    return FirebaseAuth.instance.currentUser != null;
  } catch (_) {
    return false;
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) async {
    final loc = state.matchedLocation;

    // Link público — siempre accesible
    if (loc.startsWith('/b/')) return null;

    final logged = _hasFirebaseSession;

    // ─────────────────────────────────────────────
    // MODO TRIAL (sin sesión Firebase)
    // ─────────────────────────────────────────────
    if (!logged) {
      // Trial expirado: solo /locked y /login permitidos
      final trialExpired = await TrialManager.isExpired();
      if (trialExpired) {
        if (loc == '/locked' || loc == '/login') return null;
        return '/locked';
      }

      final user = await Repositories.user().get();

      // Raíz → onboarding o dashboard según usuario
      if (loc == '/') {
        return user == null ? '/onboarding' : '/dashboard';
      }

      // Sin usuario local todavía → solo onboarding, locked, login
      if (user == null) {
        if (loc == '/onboarding' || loc == '/locked' || loc == '/login') {
          return null;
        }
        return '/onboarding';
      }

      // Usuario existe → verificar si onboarding está completo
      final needsOnboarding =
          !user.rubroSet || user.businessName.isEmpty;
      if (needsOnboarding) {
        return loc == '/onboarding' ? null : '/onboarding';
      }

      // Onboarding completo → si está en /onboarding, mandarlo a /dashboard
      if (loc == '/onboarding') return '/dashboard';
      return null;
    }

    // ─────────────────────────────────────────────
    // MODO LOGUEADO (Firebase)
    // ─────────────────────────────────────────────
    final user = await Repositories.user().get();
    final needsOnboarding =
        user == null || !user.rubroSet || user.businessName.isEmpty;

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
    GoRoute(path: '/', builder: (_, __) => const SizedBox.shrink()),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
    GoRoute(path: '/locked', builder: (_, __) => const LockedScreen()),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(
        path: '/new-appointment',
        builder: (_, __) => const NewAppointmentScreen()),
    GoRoute(
      path: '/appointment',
      builder: (_, state) {
        final appointment = state.extra is Appointment
            ? state.extra as Appointment
            : null;
        return AppointmentDetailScreen(appointment: appointment);
      },
    ),
    GoRoute(path: '/agenda', builder: (_, __) => const AgendaListScreen()),
    GoRoute(path: '/resources', builder: (_, __) => const ResourcesListScreen()),
    GoRoute(
      path: '/resources/form',
      builder: (_, state) {
        final resource = state.extra is Professional
            ? state.extra as Professional
            : null;
        return ResourceFormScreen(resource: resource);
      },
    ),
    GoRoute(path: '/schedule', builder: (_, __) => const ScheduleScreen()),
    GoRoute(
      path: '/schedule/day',
      builder: (_, state) {
        final day = state.extra is int ? state.extra as int : 1;
        return DaySlotsScreen(dayOfWeek: day);
      },
    ),
    GoRoute(path: '/business', builder: (_, __) => const EditBusinessScreen()),
    GoRoute(
      path: '/b/:uid',
      builder: (_, state) {
        final uid = state.pathParameters['uid'] ?? '';
        return PublicBookingScreen(ownerUid: uid);
      },
    ),
    GoRoute(
      path: '/b/:uid/success',
      builder: (_, state) {
        final appointment = state.extra is Appointment
            ? state.extra as Appointment
            : null;
        return BookingSuccessScreen(appointment: appointment);
      },
    ),
  ],
);