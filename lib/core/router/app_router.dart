import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/appointment.dart';
import '../../data/repositories/repositories.dart';
import '../../features/appointments/presentation/appointment_detail_screen.dart';
import '../../features/appointments/presentation/new_appointment_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) async {
    final user = await Repositories.user().get();
    final loc = state.matchedLocation;

    if (user == null) {
      return loc == '/onboarding' ? null : '/onboarding';
    }
    if (loc == '/onboarding' || loc == '/') return '/dashboard';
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
      path: '/new-appointment',
      builder: (_, __) => const NewAppointmentScreen(),
    ),
    GoRoute(
      path: '/appointment',
      builder: (_, state) {
        final appointment = state.extra is Appointment
            ? state.extra as Appointment
            : null;
        return AppointmentDetailScreen(appointment: appointment);
      },
    ),
  ],
);