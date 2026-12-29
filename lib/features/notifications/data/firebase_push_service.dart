import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../../visitors/data/visitors_repository.dart';
import 'notifications_repository.dart';
import '../presentation/notification_inbox_page.dart';
import '../presentation/notification_navigation.dart';

const _visitorApprovalCategory = 'VISITOR_APPROVAL';
const _visitorApproveAction = 'VISITOR_APPROVE';
const _visitorDeclineAction = 'VISITOR_DECLINE';

const _notificationChannel = AndroidNotificationChannel(
  'jinanam_notifications',
  'JiNANAM notifications',
  description: 'Updates and alerts for your JiNANAM account',
  importance: Importance.high,
);

final _localNotificationInitializationSettings = InitializationSettings(
  android: const AndroidInitializationSettings('ic_notification'),
  iOS: DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
    notificationCategories: [
      DarwinNotificationCategory(
        _visitorApprovalCategory,
        actions: [
          DarwinNotificationAction.plain(
            _visitorApproveAction,
            'Approve',
          ),
          DarwinNotificationAction.plain(
            _visitorDeclineAction,
            'Reject',
            options: {
              DarwinNotificationActionOption.destructive,
              DarwinNotificationActionOption.authenticationRequired,
            },
          ),
        ],
      ),
    ],
  ),
);

const _visitorApprovalNotificationDetails = NotificationDetails(
  android: AndroidNotificationDetails(
    'jinanam_notifications',
    'JiNANAM notifications',
    channelDescription: 'Updates and alerts for your JiNANAM account',
    icon: 'ic_notification',
    color: Color(0xFF0A1E45),
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.message,
    actions: [
      AndroidNotificationAction(
        _visitorApproveAction,
        'Accept',
        showsUserInterface: false,
        cancelNotification: true,
      ),
      AndroidNotificationAction(
        _visitorDeclineAction,
        'Decline',
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ],
  ),
  iOS: DarwinNotificationDetails(
    categoryIdentifier: _visitorApprovalCategory,
  ),
);

const _regularNotificationDetails = NotificationDetails(
  android: AndroidNotificationDetails(
    'jinanam_notifications',
    'JiNANAM notifications',
    channelDescription: 'Updates and alerts for your JiNANAM account',
    icon: 'ic_notification',
    color: Color(0xFF0A1E45),
    importance: Importance.high,
    priority: Priority.high,
  ),
  iOS: DarwinNotificationDetails(),
);

bool _requiresVisitorAction(Map<String, dynamic> data) {
  final requiresAction = data['requiresAction']?.toString().toLowerCase();
  final visitorStatus =
      (data['visitorStatus'] ?? data['status'])?.toString().toUpperCase();
  final visitorId = (data['visitorId'] ?? data['logId'])?.toString();
  final templateKey =
      (data['templateKey'] ?? data['template'])?.toString().toUpperCase();
  final explicitlyRequiresAction = requiresAction == 'true' &&
      (visitorStatus == null ||
          visitorStatus == 'PENDING_APPROVAL' ||
          visitorStatus == 'PENDING');
  final visitorTemplateRequiresAction =
      templateKey == 'VISITOR_APPROVAL_REQUEST';
  return (explicitlyRequiresAction || visitorTemplateRequiresAction) &&
      visitorId != null &&
      visitorId.trim().isNotEmpty;
}

String? _routeFromPayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    if (decoded is Map<String, dynamic>) {
      return (decoded['route'] ?? decoded['linkUrl'])?.toString();
    }
  } on FormatException {
    return payload;
  }
  return payload;
}

String? _titleFromPayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    if (decoded is Map<String, dynamic>) {
      return decoded['title']?.toString();
    }
  } on FormatException {
    return null;
  }
  return null;
}

String _payloadForMessage(RemoteMessage message) => jsonEncode({
      'route': message.data['route'] ?? message.data['linkUrl'],
      'title': message.notification?.title ?? message.data['title']?.toString(),
      'type': message.data['templateKey']?.toString() ??
          message.data['template']?.toString(),
      'visitorStatus':
          (message.data['visitorStatus'] ?? message.data['status'])?.toString(),
      'requiresAction': _requiresVisitorAction(message.data).toString(),
      'visitorId':
          (message.data['visitorId'] ?? message.data['logId'])?.toString(),
      if (message.data['unitId'] != null)
        'unitId': message.data['unitId']?.toString(),
      if (message.data['societyId'] != null)
        'societyId': message.data['societyId']?.toString(),
      if (message.data['visitorName'] != null)
        'visitorName': message.data['visitorName']?.toString(),
    });

Map<String, dynamic>? _decodeActionPayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    return decoded is Map<String, dynamic> ? decoded : null;
  } on FormatException {
    return null;
  }
}

int _notificationIdFor(String value) {
  var hash = 17;
  for (final codeUnit in value.codeUnits) {
    hash = (hash * 31 + codeUnit) & 0x7fffffff;
  }
  return hash;
}

Future<(bool, String)?> _submitVisitorAction(
  String visitorId,
  String actionId, {
  String? unitId,
  String? societyId,
}) async {
  final repository = VisitorsRepository();
  try {
    if (actionId == _visitorApproveAction) {
      await repository.approveVisitorRequest(
        visitorId,
        unitId: unitId,
        societyId: societyId,
      );
      return (true, 'Visitor request accepted.');
    }
    if (actionId == _visitorDeclineAction) {
      await repository.rejectVisitorRequest(
        visitorId,
        unitId: unitId,
        societyId: societyId,
      );
      return (true, 'Visitor request declined.');
    }
    return null;
  } on VisitorsException catch (error) {
    return (false, error.message);
  } finally {
    repository.close();
  }
}

Future<void> _showVisitorActionFeedback(
  FlutterLocalNotificationsPlugin plugin, {
  required String feedbackKey,
  required (bool, String) result,
}) async {
  await plugin.show(
    id: _notificationIdFor('visitor-action-$feedbackKey'),
    title: result.$1 ? 'Visitor response sent' : 'Could not respond to visitor',
    body: result.$2,
    notificationDetails: _regularNotificationDetails,
  );
}

Future<void> _handleVisitorAction(
  FlutterLocalNotificationsPlugin plugin, {
  required String? actionId,
  required String? payload,
}) async {
  if (actionId != _visitorApproveAction && actionId != _visitorDeclineAction) {
    return;
  }
  final decoded = _decodeActionPayload(payload);
  final visitorId = (decoded?['visitorId'] ?? decoded?['logId'])?.toString();
  final unitId = decoded?['unitId']?.toString();
  final societyId = decoded?['societyId']?.toString();
  if (visitorId == null || visitorId.isEmpty) {
    await _showVisitorActionFeedback(
      plugin,
      feedbackKey: DateTime.now().microsecondsSinceEpoch.toString(),
      result: (false, 'This visitor request could not be identified.'),
    );
    return;
  }

  final result = await _submitVisitorAction(
    visitorId,
    actionId!,
    unitId: unitId,
    societyId: societyId,
  );
  if (result != null) {
    if (result.$1) {
      await plugin.cancel(id: _notificationIdFor(visitorId));
    }
    await _showVisitorActionFeedback(
      plugin,
      feedbackKey: visitorId,
      result: result,
    );
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
  if (message.notification != null || !_requiresVisitorAction(message.data)) {
    return;
  }

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: _localNotificationInitializationSettings,
    onDidReceiveBackgroundNotificationResponse:
        visitorNotificationActionBackgroundHandler,
  );
  await plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_notificationChannel);

  final visitorId = message.data['visitorId']!.toString();
  await plugin.show(
    id: _notificationIdFor(visitorId),
    title: message.data['title']?.toString() ?? 'Visitor at the gate',
    body: message.data['body']?.toString() ??
        'A visitor is waiting for your approval.',
    notificationDetails: _visitorApprovalNotificationDetails,
    payload: _payloadForMessage(message),
  );
}

@pragma('vm:entry-point')
Future<void> visitorNotificationActionBackgroundHandler(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: _localNotificationInitializationSettings,
    onDidReceiveBackgroundNotificationResponse:
        visitorNotificationActionBackgroundHandler,
  );
  await plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_notificationChannel);
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
  await _handleVisitorAction(
    plugin,
    actionId: response.actionId,
    payload: response.payload,
  );
}

class FirebasePushService {
  FirebasePushService._()
      : _sessionStore = SecureAuthSessionStore(),
        _repository = NotificationsRepository();

  static final FirebasePushService instance = FirebasePushService._();
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final AuthSessionStore _sessionStore;
  final NotificationsRepository _repository;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<String?> status = ValueNotifier(null);

  FirebaseMessaging? _messaging;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _tokenSubscription;
  bool _initialized = false;
  bool _initialMessageHandled = false;
  bool _checkingInitialMessage = false;
  NotificationResponse? _initialLocalNotificationResponse;
  bool _initialLocalNotificationHandled = false;
  AuthSession? _session;

  String? get currentRole => _session?.profile.role;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      _messaging = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
      await _localNotifications.initialize(
        settings: _localNotificationInitializationSettings,
        onDidReceiveNotificationResponse: _handleLocalNotificationResponse,
        onDidReceiveBackgroundNotificationResponse:
            visitorNotificationActionBackgroundHandler,
      );
      final launchDetails =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _initialLocalNotificationResponse = launchDetails?.notificationResponse;
      }
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_notificationChannel);

      _foregroundSubscription =
          FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => unawaited(_handleRemoteNotificationResponse(message)),
      );
      // The API registers FCM device tokens; Firebase Installation IDs aren't accepted.
      // ignore: deprecated_member_use
      _tokenSubscription = _messaging!.onTokenRefresh.listen(
        _registerToken,
        onError: (Object error) {
          _setStatus('Could not refresh the push notification token: $error');
        },
      );
      _initialized = true;
      status.value = null;
    } on FirebaseException catch (error) {
      _setStatus(
        'Push notifications are not configured for this app: ${error.message ?? error.code}',
      );
    } on PlatformException catch (error) {
      _setStatus('Could not initialize push notifications: ${error.message}');
    } on MissingPluginException catch (error) {
      _setStatus('Push notification support is unavailable: ${error.message}');
    }
  }

  Future<void> onSessionChanged(AuthSession session) async {
    _session = session;
    if (!_initialized || _messaging == null) return;
    unawaited(_handleInitialMessage());
    unawaited(_handleInitialLocalNotification());
    unawaited(_registerCurrentSession());
  }

  Future<void> _handleInitialLocalNotification() async {
    final response = _initialLocalNotificationResponse;
    if (_initialLocalNotificationHandled || response == null) return;
    _initialLocalNotificationHandled = true;
    await _handleLocalNotificationResponse(response);
  }

  Future<void> _handleLocalNotificationResponse(
    NotificationResponse response,
  ) async {
    if (response.actionId == _visitorApproveAction ||
        response.actionId == _visitorDeclineAction) {
      await _handleVisitorAction(
        _localNotifications,
        actionId: response.actionId,
        payload: response.payload,
      );
      return;
    }
    _openNotificationRoute(
      _routeFromPayload(response.payload),
      notificationTitle: _titleFromPayload(response.payload),
      notificationType: _typeFromPayload(response.payload),
      visitorStatus: _visitorStatusFromPayload(response.payload),
    );
  }

  Future<void> _handleRemoteNotificationResponse(
    RemoteMessage message,
  ) async {
    final actionId = message.actionIdentifier;
    if (actionId == _visitorApproveAction ||
        actionId == _visitorDeclineAction) {
      await _handleVisitorAction(
        _localNotifications,
        actionId: actionId,
        payload: _payloadForMessage(message),
      );
      return;
    }
    _openNotificationRoute(
      message.data['route']?.toString() ?? message.data['linkUrl']?.toString(),
      notificationTitle:
          message.notification?.title ?? message.data['title']?.toString(),
      notificationType: message.data['templateKey']?.toString(),
      visitorStatus:
          (message.data['visitorStatus'] ?? message.data['status'])?.toString(),
    );
  }

  Future<void> _handleInitialMessage() async {
    final messaging = _messaging;
    if (messaging == null ||
        _session == null ||
        _initialMessageHandled ||
        _checkingInitialMessage) {
      return;
    }

    _checkingInitialMessage = true;
    try {
      final initialMessage = await messaging.getInitialMessage();
      _initialMessageHandled = true;
      if (initialMessage != null) {
        await _handleRemoteNotificationResponse(initialMessage);
      }
    } on FirebaseException catch (error) {
      _setStatus(
        'Could not open the notification: ${error.message ?? error.code}',
      );
    } on PlatformException catch (error) {
      _setStatus('Could not open the notification: ${error.message}');
    } on MissingPluginException catch (error) {
      _setStatus('Push notification support is unavailable: ${error.message}');
    } finally {
      _checkingInitialMessage = false;
    }
  }

  Future<void> _registerCurrentSession() async {
    if (_messaging == null) return;
    try {
      final platform = _platform;
      if (platform == null) {
        _setStatus('Push notifications are not supported on this device.');
        return;
      }
      final settings = await _messaging!.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        _setStatus('Push notifications are disabled in your device settings.');
        return;
      }

      // The backend's register-token endpoint stores the FCM registration token.
      // ignore: deprecated_member_use
      final token = await _messaging!.getToken();
      if (token == null || token.isEmpty) {
        _setStatus('The device did not provide a push notification token.');
        return;
      }
      if (kDebugMode) print('FCM token: $token');
      await _registerToken(token, platform);
    } on FirebaseException catch (error) {
      _setStatus(
        'Could not enable push notifications: ${error.message ?? error.code}',
      );
    } on NotificationsException catch (error) {
      _setStatus(error.message);
    } on PlatformException catch (error) {
      _setStatus('Could not enable push notifications: ${error.message}');
    } on MissingPluginException catch (error) {
      _setStatus('Push notification support is unavailable: ${error.message}');
    }
  }

  Future<void> retry() async {
    if (!_initialized) await initialize();
    try {
      final session = _session ?? await _sessionStore.read();
      if (session != null) {
        _session = session;
        await _handleInitialMessage();
        await _registerCurrentSession();
      }
    } on AuthException catch (error) {
      _setStatus(error.message);
    }
  }

  Future<void> onSessionEnded() async {
    final wasRegistered = _session != null;
    _session = null;
    if (!wasRegistered || _messaging == null) return;
    try {
      // The backend unregister endpoint removes FCM registration tokens.
      // ignore: deprecated_member_use
      final token = await _messaging!.getToken();
      if (token != null && token.isNotEmpty && _platform != null) {
        await _repository.unregisterDeviceToken(token);
      }
      _setStatus(null);
    } on FirebaseException catch (error) {
      _setStatus(
        'Could not unregister push notifications: ${error.message ?? error.code}',
      );
    } on NotificationsException catch (error) {
      _setStatus(error.message);
    } on PlatformException catch (error) {
      _setStatus('Could not unregister push notifications: ${error.message}');
    } on MissingPluginException catch (error) {
      _setStatus('Push notification support is unavailable: ${error.message}');
    }
  }

  Future<void> _registerToken(String token, [String? platform]) async {
    if (_session == null || token.isEmpty) return;
    final resolvedPlatform = platform ?? _platform;
    if (resolvedPlatform == null) {
      _setStatus('Push notifications are not supported on this device.');
      return;
    }
    try {
      await _repository.registerDeviceToken(
        token: token,
        platform: resolvedPlatform,
      );
      _setStatus(null);
    } on NotificationsException catch (error) {
      _setStatus(error.message);
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }

    await _localNotifications.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title ?? 'JiNANAM Property',
      body: body,
      notificationDetails: _requiresVisitorAction(message.data)
          ? _visitorApprovalNotificationDetails
          : _regularNotificationDetails,
      payload: _payloadForMessage(message),
    );
  }

  void _openNotificationRoute(
    String? route, {
    String? notificationTitle,
    String? notificationType,
    String? visitorStatus,
  }) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    final destination = notificationDestinationForRoute(
      route,
      currentRole: currentRole,
      notificationTitle: notificationTitle,
      notificationType: notificationType,
      visitorStatus: visitorStatus,
    );
    if (destination == null) {
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const NotificationInboxPage(),
        ),
      );
      return;
    }
    navigateToNotificationTarget(navigator, destination);
  }

  String? _typeFromPayload(String? payload) {
    final decoded = _decodeActionPayload(payload);
    return decoded?['type']?.toString();
  }

  String? _visitorStatusFromPayload(String? payload) {
    final decoded = _decodeActionPayload(payload);
    return decoded?['visitorStatus']?.toString();
  }

  String? get _platform {
    if (kIsWeb) return 'WEB';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'IOS',
      TargetPlatform.android => 'ANDROID',
      _ => null,
    };
  }

  void _setStatus(String? message) {
    status.value = message;
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _tokenSubscription?.cancel();
    _repository.close();
    status.dispose();
  }
}
