import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../amenity_event/data/amenity_event_models.dart';
import '../../data/society_admin_amenity_event_models.dart';
import '../../data/society_admin_amenity_event_repository.dart';
import '../../../data/society_admin_api.dart';

class SocietyAdminAmenityEventPage extends StatefulWidget {
  const SocietyAdminAmenityEventPage({
    super.key,
    this.repository,
    this.initialTabIndex = 0,
  }) : assert(initialTabIndex >= 0 && initialTabIndex < 2);

  final SocietyAdminAmenityEventRepository? repository;
  final int initialTabIndex;

  @override
  State<SocietyAdminAmenityEventPage> createState() =>
      _SocietyAdminAmenityEventPageState();
}

class _SocietyAdminAmenityEventPageState
    extends State<SocietyAdminAmenityEventPage> {
  late final SocietyAdminAmenityEventRepository _repository;
  late Future<SocietyAdminAmenityEventData> _data;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminAmenityEventRepository();
    _data = _repository.loadData();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadData();
    setState(() => _data = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        initialIndex: widget.initialTabIndex,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Amenity & Event'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.accentLight,
              tabs: [
                Tab(text: 'Amenities'),
                Tab(text: 'Events'),
              ],
            ),
          ),
          body: FutureBuilder<SocietyAdminAmenityEventData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _AmenityEventError(
                  message: _errorMessage(snapshot.error!),
                  onRetry: _reload,
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              final data = snapshot.data!;
              return TabBarView(
                children: [
                  _AmenitiesList(
                    amenities: data.amenities,
                    onRefresh: _reload,
                  ),
                  _EventsList(events: data.events, onRefresh: _reload),
                ],
              );
            },
          ),
        ),
      );
}

class _AmenitiesList extends StatelessWidget {
  const _AmenitiesList({
    required this.amenities,
    required this.onRefresh,
  });

  final List<ResidentAmenity> amenities;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _ModuleSummary(
              title: 'Society amenities',
              count: amenities.length,
              icon: Icons.pool_outlined,
            ),
            const SizedBox(height: 12),
            if (amenities.isEmpty)
              const _AmenityEventEmpty(message: 'No amenities are configured.')
            else
              for (final amenity in amenities) _AmenityCard(amenity: amenity),
          ],
        ),
      );
}

class _EventsList extends StatelessWidget {
  const _EventsList({required this.events, required this.onRefresh});

  final List<SocietyAdminEvent> events;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _ModuleSummary(
              title: 'Community events',
              count: events.length,
              icon: Icons.celebration_outlined,
            ),
            const SizedBox(height: 12),
            if (events.isEmpty)
              const _AmenityEventEmpty(message: 'No community events found.')
            else
              for (final event in events) _EventCard(event: event),
          ],
        ),
      );
}

class _ModuleSummary extends StatelessWidget {
  const _ModuleSummary({
    required this.title,
    required this.count,
    required this.icon,
  });

  final String title;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: ListTile(
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title),
          subtitle: const Text('Society-wide'),
          trailing: Text(
            '$count',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

class _AmenityCard extends StatelessWidget {
  const _AmenityCard({required this.amenity});

  final ResidentAmenity amenity;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      amenity.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _StatusLabel(
                    label: amenity.active ? 'ACTIVE' : 'INACTIVE',
                    active: amenity.active,
                  ),
                ],
              ),
              if (amenity.description?.isNotEmpty == true) ...[
                const SizedBox(height: 4),
                Text(
                  amenity.description!,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ],
              const SizedBox(height: 8),
              _AmenityDetail(
                label: 'Charge',
                value: amenity.rateLabel,
              ),
              _AmenityDetail(
                label: 'Booking',
                value: '${amenity.slotMinutes} min · '
                    '${amenity.bookingMode == 'EXCLUSIVE' ? 'exclusive' : 'capacity ${amenity.capacity}'}',
              ),
              _AmenityDetail(
                label: 'Hours',
                value: '${amenity.openTime}–${amenity.closeTime}',
              ),
              _AmenityDetail(
                label: 'Available',
                value: _weekdays(amenity.availableDays),
              ),
            ],
          ),
        ),
      );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final SocietyAdminEvent event;

  @override
  Widget build(BuildContext context) {
    final billing = switch (event.billing) {
      'SOCIETY_HOSTED' => 'Society hosted',
      'HOST_UNIT' => 'Host unit ${event.hostUnitLabel ?? '—'}',
      'PER_ATTENDEE' => '${_money(event.ticketPriceMinor)} per guest',
      _ => event.billing,
    };
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _StatusLabel(
                  label: event.status,
                  active: event.status == 'PUBLISHED',
                ),
              ],
            ),
            if (event.description?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(
                event.description!,
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ],
            const SizedBox(height: 8),
            _AmenityDetail(label: 'Venue', value: event.amenityName),
            _AmenityDetail(
              label: 'When',
              value:
                  '${_dateTime(event.startsAt)} – ${_dateTime(event.endsAt)}',
            ),
            _AmenityDetail(label: 'Billing', value: billing),
            _AmenityDetail(
              label: 'RSVPs',
              value: '${event.acceptedCount}/${event.invitedCount} accepted · '
                  '${event.declinedCount} declined · ${event.guestCount} guests',
            ),
          ],
        ),
      ),
    );
  }
}

class _AmenityDetail extends StatelessWidget {
  const _AmenityDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          '$label: $value',
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
      );
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: TextStyle(
          color: active ? AppColors.success : AppColors.grey,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      );
}

class _AmenityEventEmpty extends StatelessWidget {
  const _AmenityEventEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey),
            ),
          ),
        ),
      );
}

class _AmenityEventError extends StatelessWidget {
  const _AmenityEventError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, color: AppColors.error),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}

String _errorMessage(Object error) => error is SocietyAdminApiException
    ? error.message
    : 'Could not load amenity and event records.';

String _weekdays(List<bool> days) {
  const labels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  final enabled = [
    for (var index = 0; index < days.length && index < labels.length; index++)
      if (days[index]) labels[index],
  ];
  if (enabled.isEmpty) return 'None';
  return enabled.length == 7 ? 'Every day' : enabled.join(', ');
}

String _money(int minor) => '₹${(minor / 100).toStringAsFixed(2)}';

String _dateTime(DateTime value) => '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/'
    '${value.year} ${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';
