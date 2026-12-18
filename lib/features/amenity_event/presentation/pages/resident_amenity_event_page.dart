import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/amenity_event_models.dart';
import '../../data/amenity_event_repository.dart';

class ResidentAmenityEventPage extends StatefulWidget {
  const ResidentAmenityEventPage({
    super.key,
    this.repository,
    this.initialTabIndex = 0,
  }) : assert(initialTabIndex >= 0 && initialTabIndex < 2);

  final ResidentAmenityEventRepository? repository;
  final int initialTabIndex;

  @override
  State<ResidentAmenityEventPage> createState() =>
      _ResidentAmenityEventPageState();
}

class _ResidentAmenityEventPageState extends State<ResidentAmenityEventPage>
    with SingleTickerProviderStateMixin {
  late final ResidentAmenityEventRepository _repository;
  late final TabController _tabController;

  bool _loading = true;
  String? _error;
  bool _slotsLoading = false;
  String? _slotsError;
  bool _actionPending = false;
  List<ResidentAmenity> _amenities = const [];
  List<ResidentAmenitySlot> _slots = const [];
  List<ResidentAmenityBooking> _bookings = const [];
  List<ResidentCommunityEvent> _events = const [];
  Map<String, ResidentEventRsvp> _myRsvps = const {};
  String? _amenityId;
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  ResidentAmenity? get _selectedAmenity {
    for (final amenity in _amenities) {
      if (amenity.id == _amenityId) return amenity;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ResidentAmenityEventRepository();
    _tabController = TabController(
      length: 2,
      initialIndex: widget.initialTabIndex,
      vsync: this,
    )..addListener(() {
        if (mounted) setState(() {});
      });
    _refresh();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _repository.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Future.wait<Object>([
        _repository.loadAmenities(),
        _repository.loadMyBookings(),
        _repository.loadPublishedEvents(),
        _repository.loadMyEventInvitations(),
      ]);
      final amenities = result[0] as List<ResidentAmenity>;
      final bookings = result[1] as List<ResidentAmenityBooking>;
      final events = result[2] as List<ResidentCommunityEvent>;
      final invitations = result[3] as List<ResidentEventInvitation>;
      final rsvps = <String, ResidentEventRsvp>{
        for (final invitation in invitations)
          if (invitation.myRsvp != null)
            invitation.event.id: invitation.myRsvp!,
      };
      if (!mounted) return;
      setState(() {
        _amenities = amenities.where((amenity) => amenity.active).toList();
        _bookings = bookings;
        _events = events.where((event) => event.status == 'PUBLISHED').toList();
        _myRsvps = rsvps;
        if (!_amenities.any((amenity) => amenity.id == _amenityId)) {
          _amenityId = _amenities.isEmpty ? null : _amenities.first.id;
        }
        _loading = false;
      });
      await _loadSlots();
    } on ResidentAmenityEventException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Widget _viewBookingsButton() => TextButton.icon(
        onPressed: _showMyBookings,
        icon: const Icon(Icons.event_note_outlined, size: 17),
        label: const Text('View bookings'),
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      );

  Future<void> _showMyBookings() async {
    final bookings = [..._bookings]
      ..sort((first, second) => second.startsAt.compareTo(first.startsAt));
    final eventRsvps = _events
        .where((event) => _myRsvps.containsKey(event.id))
        .toList()
      ..sort((first, second) => first.startsAt.compareTo(second.startsAt));

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'My bookings',
                          style: TextStyle(
                            color: AppColors.black,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                    children: [
                      _sectionTitle(
                        'Amenity bookings',
                        Icons.event_note_rounded,
                      ),
                      const SizedBox(height: 10),
                      if (bookings.isEmpty)
                        const _EmptyCard(
                          icon: Icons.event_note_outlined,
                          title: 'No bookings yet',
                          message:
                              'Your amenity reservations will appear here.',
                        )
                      else
                        ...bookings.map(
                          (booking) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _BookingCard(
                              booking: booking,
                              busy: false,
                              onCancel: null,
                              onTap: () => _showBookingDetails(booking),
                            ),
                          ),
                        ),
                      const SizedBox(height: 14),
                      _sectionTitle(
                        'Event registrations',
                        Icons.celebration_outlined,
                      ),
                      const SizedBox(height: 10),
                      if (eventRsvps.isEmpty)
                        const _EmptyCard(
                          icon: Icons.celebration_outlined,
                          title: 'No event registrations',
                          message: 'Your event responses will appear here.',
                        )
                      else
                        ...eventRsvps.map(
                          (event) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _EventRsvpCard(
                              event: event,
                              rsvp: _myRsvps[event.id]!,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showBookingDetails(ResidentAmenityBooking booking) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.82,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          booking.amenityName,
                          style: const TextStyle(
                            color: AppColors.black,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: [
                      _bookingDetailRow('Amenity', booking.amenityName),
                      _bookingDetailRow('Unit', booking.unitLabel),
                      _bookingDetailRow('Date', _formatDate(booking.startsAt)),
                      _bookingDetailRow(
                        'Start time',
                        _formatTime(context, booking.startsAt),
                      ),
                      _bookingDetailRow(
                        'End time',
                        _formatTime(context, booking.endsAt),
                      ),
                      _bookingDetailRow(
                        'People',
                        '${booking.persons} '
                            '${booking.persons == 1 ? 'person' : 'people'}',
                      ),
                      _bookingDetailRow(
                        'Booking type',
                        _humanStatus(booking.kind),
                      ),
                      _bookingDetailRow('Status', _humanStatus(booking.status)),
                      _bookingDetailRow(
                        'Rate at booking',
                        _money(booking.rateAtBookingMinor),
                      ),
                      _bookingDetailRow(
                        'Total charge',
                        _money(booking.chargeMinor),
                      ),
                      _bookingDetailRow(
                        'Net charge',
                        _money(booking.netChargeMinor),
                      ),
                      _bookingDetailRow(
                        'Notes',
                        booking.notes?.trim().isNotEmpty == true
                            ? booking.notes!.trim()
                            : 'None',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bookingDetailRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 118,
              child: Text(
                label,
                style: const TextStyle(color: AppColors.grey, fontSize: 13),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  Future<void> _loadSlots() async {
    final amenity = _selectedAmenity;
    if (amenity == null) {
      if (mounted) setState(() => _slots = const []);
      return;
    }
    setState(() {
      _slotsLoading = true;
      _slotsError = null;
    });
    try {
      final slots = await _repository.loadSlots(
        amenityId: amenity.id,
        date: _selectedDate,
      );
      if (!mounted) return;
      setState(() {
        _slots = slots;
        _slotsLoading = false;
      });
    } on ResidentAmenityEventException catch (error) {
      if (!mounted) return;
      setState(() {
        _slotsError = error.message;
        _slotsLoading = false;
      });
    }
  }

  Future<void> _selectDate() async {
    final amenity = _selectedAmenity;
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDate = today.add(
      Duration(days: amenity?.advanceBookingDays ?? 365),
    );
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: lastDate.isBefore(today) ? today : lastDate,
      helpText: 'Select booking date',
    );
    if (date == null || !mounted) return;
    setState(() => _selectedDate = DateUtils.dateOnly(date));
    await _loadSlots();
  }

  Future<void> _bookSlot(ResidentAmenitySlot slot) async {
    final amenity = _selectedAmenity;
    if (amenity == null || !slot.canBook) return;
    final persons = await showDialog<int>(
      context: context,
      builder: (context) => _BookingConfirmationDialog(
        amenity: amenity,
        slot: slot,
      ),
    );
    if (persons == null || !mounted) return;
    setState(() => _actionPending = true);
    try {
      await _repository.createBooking(
        amenityId: amenity.id,
        startsAt: slot.startsAt,
        endsAt: slot.endsAt,
        persons: persons,
      );
      if (!mounted) return;
      _showMessage('Your ${amenity.name} slot has been booked.');
      await _refresh();
    } on ResidentAmenityEventException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _actionPending = false);
    }
  }

  Future<void> _cancelBooking(ResidentAmenityBooking booking) async {
    final cancel = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: Text(
          'Cancel your ${booking.amenityName} booking for '
          '${_formatDate(booking.startsAt)} at '
          '${_formatTime(context, booking.startsAt)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (cancel != true || !mounted) return;
    setState(() => _actionPending = true);
    try {
      await _repository.cancelBooking(booking.id);
      if (!mounted) return;
      _showMessage('Booking cancelled.');
      await _refresh();
    } on ResidentAmenityEventException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _actionPending = false);
    }
  }

  Future<void> _respondToEvent(
    ResidentCommunityEvent event,
    String response,
  ) async {
    setState(() => _actionPending = true);
    try {
      final rsvp = await _repository.respondToEvent(
        eventId: event.id,
        response: response,
        guests: response == 'ACCEPTED' ? 1 : 0,
      );
      if (!mounted) return;
      setState(() => _myRsvps = {..._myRsvps, event.id: rsvp});
      _showMessage(
          response == 'ACCEPTED' ? 'RSVP confirmed.' : 'RSVP declined.');
    } on ResidentAmenityEventException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _actionPending = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.primary,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _ErrorState(message: _error!, onRetry: _refresh)
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildAmenitiesTab(),
                            _buildEventsTab(),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (canPop)
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amenity & Event',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Book facilities and stay in the loop',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loading ? null : _refresh,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TabBar(
            controller: _tabController,
            indicatorColor: AppColors.accentLight,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600),
            tabs: const [
              Tab(text: 'Amenities'),
              Tab(text: 'Events'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmenitiesTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionTitle('Book an amenity', Icons.pool_outlined),
              ),
              _viewBookingsButton(),
            ],
          ),
          const SizedBox(height: 12),
          if (_amenities.isEmpty)
            const _EmptyCard(
              icon: Icons.apartment_rounded,
              title: 'No amenities available',
              message: 'There are no active amenities to book right now.',
            )
          else ...[
            DropdownButtonFormField<String>(
              initialValue: _amenityId,
              decoration: _inputDecoration('Amenity'),
              items: _amenities
                  .map(
                    (amenity) => DropdownMenuItem(
                      value: amenity.id,
                      child: Text(
                        amenity.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _actionPending
                  ? null
                  : (value) {
                      setState(() {
                        _amenityId = value;
                        _slots = const [];
                      });
                      _loadSlots();
                    },
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: _selectDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: _inputDecoration('Booking date'),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 19),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_formatDate(_selectedDate))),
                    const Icon(Icons.keyboard_arrow_down_rounded),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_selectedAmenity case final amenity?)
              _AmenityInfoCard(amenity: amenity, date: _selectedDate),
            const SizedBox(height: 14),
            _sectionTitle('Available slots', Icons.schedule_rounded),
            const SizedBox(height: 10),
            if (_slotsLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_slotsError != null)
              _InlineError(message: _slotsError!, onRetry: _loadSlots)
            else if (_slots.isEmpty)
              const _EmptyCard(
                icon: Icons.event_busy_outlined,
                title: 'No slots on this date',
                message: 'Choose another date to check availability.',
              )
            else
              _buildSlotGrid(),
          ],
          const SizedBox(height: 26),
          _sectionTitle('My bookings', Icons.event_note_rounded),
          const SizedBox(height: 10),
          _buildBookings(),
        ],
      ),
    );
  }

  Widget _buildSlotGrid() {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: _slots.map((slot) {
        final canBook = slot.canBook;
        final label = slot.elapsed
            ? 'Passed'
            : !slot.available || slot.placesLeft <= 0
                ? 'Full'
                : '${slot.placesLeft} left';
        return InkWell(
          onTap: canBook && !_actionPending ? () => _bookSlot(slot) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: (MediaQuery.sizeOf(context).width - 54) / 2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: canBook ? Colors.white : AppColors.slateTint,
              border: Border.all(
                color:
                    canBook ? AppColors.primaryTintStrong : AppColors.lightGrey,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_formatTime(context, slot.startsAt)} – '
                  '${_formatTime(context, slot.endsAt)}',
                  style: TextStyle(
                    color: canBook ? AppColors.black : AppColors.grey,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  style: TextStyle(
                    color: slot.elapsed
                        ? AppColors.grey
                        : canBook
                            ? AppColors.success
                            : AppColors.error,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBookings() {
    final sorted = [..._bookings]
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
    if (sorted.isEmpty) {
      return const _EmptyCard(
        icon: Icons.event_note_outlined,
        title: 'No bookings yet',
        message: 'Your amenity reservations will appear here.',
      );
    }
    return Column(
      children: sorted
          .map(
            (booking) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BookingCard(
                booking: booking,
                busy: _actionPending,
                onCancel: booking.status == 'CONFIRMED' &&
                        booking.startsAt.isAfter(DateTime.now())
                    ? () => _cancelBooking(booking)
                    : null,
                onTap: () => _showBookingDetails(booking),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildEventsTab() {
    final sorted = [..._events]
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionTitle(
                  'Community events',
                  Icons.celebration_outlined,
                ),
              ),
              _viewBookingsButton(),
            ],
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            const _EmptyCard(
              icon: Icons.celebration_outlined,
              title: 'No upcoming events',
              message: 'Published community events will show up here.',
            )
          else
            ...sorted.map((event) {
              final rsvp = _myRsvps[event.id];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EventCard(
                  event: event,
                  rsvp: rsvp,
                  busy: _actionPending,
                  onRespond: (response) => _respondToEvent(event, response),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) => Row(
        children: [
          Icon(icon, size: 19, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );

  InputDecoration _inputDecoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
      );
}

class _BookingConfirmationDialog extends StatefulWidget {
  const _BookingConfirmationDialog({
    required this.amenity,
    required this.slot,
  });

  final ResidentAmenity amenity;
  final ResidentAmenitySlot slot;

  @override
  State<_BookingConfirmationDialog> createState() =>
      _BookingConfirmationDialogState();
}

class _BookingConfirmationDialogState
    extends State<_BookingConfirmationDialog> {
  int _persons = 1;

  @override
  Widget build(BuildContext context) {
    final amenity = widget.amenity;
    final estimate = amenity.ratePerPersonPerHourMinor * _persons;
    return AlertDialog(
      title: const Text('Book amenity slot'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_formatDate(widget.slot.startsAt)} · '
            '${_formatTime(context, widget.slot.startsAt)} – '
            '${_formatTime(context, widget.slot.endsAt)}',
            style: const TextStyle(color: AppColors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          _detailRow('Amenity', amenity.name),
          _detailRow('Rate', amenity.rateLabel),
          const SizedBox(height: 12),
          const Text(
            'Persons / family members',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Row(
            children: [
              IconButton(
                onPressed:
                    _persons > 1 ? () => setState(() => _persons--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_persons',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed: _persons < amenity.capacity
                    ? () => setState(() => _persons++)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
              Text(
                'Max ${amenity.capacity}',
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ],
          ),
          if (amenity.paid) ...[
            const Divider(),
            _detailRow('Estimated charge', _money(estimate)),
            const SizedBox(height: 4),
            const Text(
              'Final charges are confirmed by the property.',
              style: TextStyle(color: AppColors.grey, fontSize: 11),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _persons),
          child: const Text('Confirm booking'),
        ),
      ],
    );
  }
}

class _AmenityInfoCard extends StatelessWidget {
  const _AmenityInfoCard({required this.amenity, required this.date});

  final ResidentAmenity amenity;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.apartment_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${amenity.name} · ${amenity.rateLabel}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${_formatDate(date)} · ${amenity.openTime}–${amenity.closeTime}',
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
                if (amenity.description?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    amenity.description!,
                    style: const TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.busy,
    required this.onCancel,
    required this.onTap,
  });

  final ResidentAmenityBooking booking;
  final bool busy;
  final VoidCallback? onCancel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isConfirmed = booking.status == 'CONFIRMED';
    final statusColor = isConfirmed ? AppColors.success : AppColors.grey;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.amenityName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    _humanStatus(booking.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.grey,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${_formatDate(booking.startsAt)} · '
                '${_formatTime(context, booking.startsAt)} – '
                '${_formatTime(context, booking.endsAt)}',
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                '${booking.persons} ${booking.persons == 1 ? 'person' : 'people'}'
                '${booking.netChargeMinor > 0 ? ' · ${_money(booking.netChargeMinor)}' : ''}',
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
              if (onCancel != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy ? null : onCancel,
                    style:
                        TextButton.styleFrom(foregroundColor: AppColors.error),
                    child: const Text('Cancel booking'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EventRsvpCard extends StatelessWidget {
  const _EventRsvpCard({
    required this.event,
    required this.rsvp,
  });

  final ResidentCommunityEvent event;
  final ResidentEventRsvp rsvp;

  @override
  Widget build(BuildContext context) {
    final responseLabel = switch (rsvp.response) {
      'ACCEPTED' => 'Attending',
      'DECLINED' => 'Declined',
      'PENDING' => 'Awaiting response',
      _ => rsvp.response.replaceAll('_', ' '),
    };
    final responseColor = switch (rsvp.response) {
      'ACCEPTED' => AppColors.success,
      'DECLINED' => AppColors.error,
      _ => AppColors.accent,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.title,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                responseLabel,
                style: TextStyle(
                  color: responseColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_formatDate(event.startsAt)} · '
            '${_formatTime(context, event.startsAt)} – '
            '${_formatTime(context, event.endsAt)}',
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            '${event.amenityName} · '
            '${rsvp.guests} ${rsvp.guests == 1 ? 'guest' : 'guests'}',
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.rsvp,
    required this.busy,
    required this.onRespond,
  });

  final ResidentCommunityEvent event;
  final ResidentEventRsvp? rsvp;
  final bool busy;
  final ValueChanged<String> onRespond;

  @override
  Widget build(BuildContext context) {
    final canRespond = event.endsAt.isAfter(DateTime.now());
    final accepted = rsvp?.response == 'ACCEPTED';
    final declined = rsvp?.response == 'DECLINED';
    final eventPassed = !canRespond;
    final status = eventPassed
        ? 'Completed'
        : accepted
            ? 'Attending'
            : declined
                ? 'Declined'
                : event.startsAt.isBefore(DateTime.now())
                    ? 'Ongoing'
                    : 'Upcoming';
    final spotsLeft = event.maxGuests == null
        ? 'Open capacity'
        : '${(event.maxGuests! - event.guestCount).clamp(0, event.maxGuests!)} '
            'spot(s) left';
    final price = event.billing == 'PER_ATTENDEE'
        ? '${_money(event.ticketPriceMinor)} per guest'
        : event.billing == 'HOST_UNIT'
            ? 'Hosted event'
            : 'Society hosted · Free';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppColors.amberTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.celebration_outlined,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status,
                      style: TextStyle(
                        color: accepted
                            ? AppColors.success
                            : eventPassed
                                ? AppColors.grey
                                : AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _eventDetail(
            Icons.calendar_month_outlined,
            '${_formatDate(event.startsAt)} · '
            '${_formatTime(context, event.startsAt)} – '
            '${_formatTime(context, event.endsAt)}',
          ),
          _eventDetail(
            Icons.place_outlined,
            '${event.venueNote?.isNotEmpty == true ? event.venueNote! : ''}'
            '${event.venueNote?.isNotEmpty == true ? ' · ' : ''}'
            '${event.amenityName}',
          ),
          _eventDetail(Icons.people_outline, spotsLeft),
          _eventDetail(Icons.confirmation_number_outlined, price),
          if (event.description?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              event.description!,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
          if (event.rsvpBy != null) ...[
            const SizedBox(height: 8),
            Text('RSVP by ${_formatDate(event.rsvpBy!)}',
                style: const TextStyle(color: AppColors.grey, fontSize: 11)),
          ],
          if (canRespond) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed:
                        busy || accepted ? null : () => onRespond('ACCEPTED'),
                    child: Text(accepted ? 'Attending ✓' : 'Attend event'),
                  ),
                ),
                if (accepted) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => onRespond('DECLINED'),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error),
                      child: const Text('Cancel registration'),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (rsvp != null && !accepted && rsvp!.response != 'PENDING') ...[
            const SizedBox(height: 8),
            Text(
              'Your response: ${_humanStatus(rsvp!.response)}',
              style: const TextStyle(color: AppColors.grey, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _eventDetail(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.grey),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ),
          ],
        ),
      );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined,
                  color: AppColors.error, size: 42),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.redTint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: const TextStyle(color: AppColors.error)),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lightGrey),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.grey, size: 34),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ],
        ),
      );
}

Widget _detailRow(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.grey)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

String _formatDate(DateTime date) =>
    '${_weekdayNames[date.toLocal().weekday % 7]}, '
    '${date.toLocal().day} ${_monthNames[date.toLocal().month - 1]} '
    '${date.toLocal().year}';

const _weekdayNames = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatTime(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date.toLocal()),
    );

String _money(int minorUnits) => '₹${(minorUnits / 100).toStringAsFixed(2)}';

String _humanStatus(String status) => switch (status) {
      'CONFIRMED' => 'Confirmed',
      'CANCELLED' => 'Cancelled',
      'COMPLETED' => 'Completed',
      'NO_SHOW' => 'No show',
      _ => status.replaceAll('_', ' '),
    };
