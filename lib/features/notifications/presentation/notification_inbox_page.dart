import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../data/notification_item.dart';
import '../data/firebase_push_service.dart';
import '../data/notifications_repository.dart';
import '../../visitors/data/visitors_repository.dart';
import 'notification_navigation.dart';

class NotificationInboxPage extends StatefulWidget {
  const NotificationInboxPage({
    super.key,
    this.repository,
    this.visitorRepository,
  });

  final NotificationsRepository? repository;
  final VisitorsRepository? visitorRepository;

  @override
  State<NotificationInboxPage> createState() => _NotificationInboxPageState();
}

class _NotificationInboxPageState extends State<NotificationInboxPage> {
  late final NotificationsRepository _repository;
  late final bool _ownsRepository;
  late final VisitorsRepository _visitorRepository;
  late final bool _ownsVisitorRepository;
  List<NotificationItem> _notifications = const [];
  String? _error;
  bool _loading = true;
  bool _markingAllRead = false;
  final Set<String> _respondingVisitorIds = {};

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? NotificationsRepository();
    _ownsRepository = widget.repository == null;
    _visitorRepository = widget.visitorRepository ?? VisitorsRepository();
    _ownsVisitorRepository = widget.visitorRepository == null;
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notifications = await _repository.loadNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _loading = false;
      });
    } on NotificationsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _markRead(NotificationItem notification) async {
    if (notification.read) return;
    try {
      await _repository.markAsRead(notification.id);
      if (!mounted) return;
      setState(() {
        _notifications = [
          for (final item in _notifications)
            if (item.id == notification.id) item.copyWith(read: true) else item,
        ];
        _error = null;
      });
    } on NotificationsException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    }
  }

  Future<void> _openNotification(NotificationItem notification) async {
    if (!notification.read) await _markRead(notification);
    if (!mounted) return;
    final destination = notificationDestinationForRoute(
      notification.linkUrl,
      currentRole: FirebasePushService.instance.currentRole,
      notificationTitle: notification.title,
      notificationType: notification.type,
    );
    if (destination == null) return;
    navigateToNotificationTarget(Navigator.of(context), destination);
  }

  Future<void> _respondToVisitor(
    NotificationItem notification, {
    required bool approve,
  }) async {
    final visitorId = notification.visitorId;
    if (!notification.canRespondToVisitor ||
        visitorId == null ||
        _respondingVisitorIds.contains(visitorId)) {
      return;
    }

    setState(() => _respondingVisitorIds.add(visitorId));
    try {
      if (approve) {
        await _visitorRepository.approveVisitorRequest(visitorId);
      } else {
        await _visitorRepository.rejectVisitorRequest(visitorId);
      }

      String? readError;
      try {
        await _repository.markAsRead(notification.id);
      } on NotificationsException catch (error) {
        readError = error.message;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            readError == null
                ? (approve
                    ? 'Visitor entry accepted.'
                    : 'Visitor entry declined.')
                : 'Visitor response sent, but the notification could not be marked read: $readError',
          ),
        ),
      );
      await _loadNotifications();
    } on VisitorsException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _respondingVisitorIds.remove(visitorId));
    }
  }

  Future<void> _markAllRead() async {
    setState(() {
      _markingAllRead = true;
      _error = null;
    });
    try {
      await _repository.markAllAsRead();
      if (!mounted) return;
      setState(() {
        _notifications = [
          for (final item in _notifications) item.copyWith(read: true),
        ];
        _markingAllRead = false;
      });
    } on NotificationsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _markingAllRead = false;
      });
    }
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    if (_ownsVisitorRepository) _visitorRepository.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((item) => !item.read).length;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: _markingAllRead ? null : _markAllRead,
              child: _markingAllRead
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Mark all read',
                      style: TextStyle(color: Colors.white),
                    ),
            ),
        ],
      ),
      body: Column(
        children: [
          ValueListenableBuilder<String?>(
            valueListenable: FirebasePushService.instance.status,
            builder: (context, status, _) {
              if (status == null) return const SizedBox.shrink();
              return MaterialBanner(
                content: Text(status),
                leading: const Icon(Icons.info_outline_rounded),
                backgroundColor: AppColors.amberTint,
                actions: [
                  TextButton(
                    onPressed: FirebasePushService.instance.retry,
                    child: const Text('Retry'),
                  ),
                ],
              );
            },
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadNotifications,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _notifications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          const Icon(Icons.notifications_off_outlined, size: 44),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: _loadNotifications,
              child: const Text('Try again'),
            ),
          ),
        ],
      );
    }

    if (_notifications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 140),
          Icon(
            Icons.notifications_none_rounded,
            size: 52,
            color: AppColors.grey,
          ),
          SizedBox(height: 12),
          Center(
            child: Text(
              'You’re all caught up',
              style: TextStyle(
                color: AppColors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ..._notifications.map(_buildNotificationCard),
      ],
    );
  }

  Widget _buildNotificationCard(NotificationItem notification) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: notification.read ? AppColors.white : AppColors.primaryTint,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: notification.read
              ? AppColors.lightGrey
              : AppColors.primaryTintStrong,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: notification.read && notification.linkUrl == null
            ? null
            : () => _openNotification(notification),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                notification.read
                    ? Icons.notifications_none_rounded
                    : Icons.notifications_active_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: const TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!notification.read)
                          const CircleAvatar(
                            radius: 4,
                            backgroundColor: AppColors.primary,
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.message,
                      style: const TextStyle(
                        color: AppColors.grey,
                        height: 1.4,
                      ),
                    ),
                    if (notification.createdAt case final createdAt?) ...[
                      const SizedBox(height: 8),
                      Text(
                        _formatDate(createdAt),
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (notification.canRespondToVisitor) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _respondingVisitorIds
                                      .contains(notification.visitorId)
                                  ? null
                                  : () => _respondToVisitor(
                                        notification,
                                        approve: false,
                                      ),
                              child: const Text('Decline'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: _respondingVisitorIds
                                      .contains(notification.visitorId)
                                  ? null
                                  : () => _respondToVisitor(
                                        notification,
                                        approve: true,
                                      ),
                              child: _respondingVisitorIds
                                      .contains(notification.visitorId)
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Accept'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    final date = '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
    final time = '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    return '$date, $time';
  }
}

class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({super.key, this.onClosed});

  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () async {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const NotificationInboxPage(),
          ),
        );
        onClosed?.call();
      },
      icon: const Icon(Icons.notifications_none_rounded),
    );
  }
}
