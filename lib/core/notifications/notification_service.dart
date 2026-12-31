
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

const String _taskName = 'agendaok_public_appointments_check';
const String _uniqueTaskName = 'agendaok_public_appointments_periodic';

const String _lastCheckKey = 'agendaok_last_public_appointment_check';
const String _userIdKey = 'agendaok_notification_user_id';
const String _notifiedIdsKey = 'agendaok_notified_appointment_ids';

final FlutterLocalNotificationsPlugin _notifications =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void agendaOkCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();

      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      final preferences = await SharedPreferences.getInstance();

      final uid = preferences.getString(_userIdKey);

      if (uid == null || uid.isEmpty) {
        return true;
      }

      await _initializeNotifications();

      final lastCheck = preferences.getString(_lastCheckKey);

      if (lastCheck == null) {
        return true;
      }

      final notifiedJson =
          preferences.getString(_notifiedIdsKey) ?? '[]';

      final List<dynamic> storedIds = jsonDecode(notifiedJson);

      final notifiedIds = storedIds.map((e) => e.toString()).toSet();

      final appointments = await FirebaseFirestore.instance
          .collection('appointments')
          .where('ownerUid', isEqualTo: uid)
          .where('origin', isEqualTo: 'public')
          .where('createdAt', isGreaterThanOrEqualTo: lastCheck)
          .orderBy('createdAt')
          .get();

      String newestDate = lastCheck;
      bool hasNewAppointments = false;

      for (final document in appointments.docs) {
        final data = document.data();

        final createdAt = data['createdAt']?.toString() ?? '';

        if (createdAt.isEmpty) continue;

        if (createdAt.compareTo(newestDate) > 0) {
          newestDate = createdAt;
        }

        if (notifiedIds.contains(document.id)) {
          continue;
        }

        final clientName =
            data['clientName']?.toString() ?? 'Nuevo cliente';

        final serviceName =
            data['serviceName']?.toString() ?? 'Nuevo agendamiento';

        final notificationId = _stableNotificationId(document.id);

        await _notifications.show(
          notificationId,
          'Nueva reserva en AgendaOK',
          '$clientName reservó: $serviceName',
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'agendaok_public_reservations',
              'Nuevas reservas',
              channelDescription:
                  'Notificaciones de reservas realizadas por clientes',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
          payload: document.id,
        );

        notifiedIds.add(document.id);
        hasNewAppointments = true;
      }

      // Guardar el cursor y los IDs después de procesar las reservas.
      if (newestDate != lastCheck || hasNewAppointments) {
        await preferences.setString(_lastCheckKey, newestDate);

        await preferences.setString(
          _notifiedIdsKey,
          jsonEncode(notifiedIds.toList()),
        );
      }

      return true;
    } catch (e, stackTrace) {
      debugPrint('Error revisando reservas públicas: $e');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  });
}

int _stableNotificationId(String value) {
  // Hash determinístico para conservar el mismo ID entre ejecuciones.
  var hash = 0;

  for (final codeUnit in value.codeUnits) {
    hash = (hash * 31 + codeUnit) & 0x7fffffff;
  }

  return hash;
}

Future<void> _initializeNotifications() async {
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );

  await _notifications.initialize(settings);
}

class NotificationService {
  static Future<void> initialize() async {
    await _initializeNotifications();

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

    await Workmanager().initialize(
      agendaOkCallbackDispatcher,
    );
  }

  static Future<void> registerForUser(String uid) async {
    if (uid.isEmpty) return;

    final preferences = await SharedPreferences.getInstance();

    final previousUid = preferences.getString(_userIdKey);

    if (previousUid != uid) {
      await preferences.remove(_lastCheckKey);
      await preferences.remove(_notifiedIdsKey);
    }

    await preferences.setString(_userIdKey, uid);

    // Establecer el punto de partida sin notificar reservas antiguas.
    if (!preferences.containsKey(_lastCheckKey)) {
      await preferences.setString(
        _lastCheckKey,
        DateTime.now().toIso8601String(),
      );
    }

    await Workmanager().registerPeriodicTask(
      _uniqueTaskName,
      _taskName,
      frequency: const Duration(hours: 1),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
  }

  static Future<void> unregister() async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.remove(_userIdKey);
    await preferences.remove(_lastCheckKey);
    await preferences.remove(_notifiedIdsKey);

    await Workmanager().cancelByUniqueName(_uniqueTaskName);
  }
}
