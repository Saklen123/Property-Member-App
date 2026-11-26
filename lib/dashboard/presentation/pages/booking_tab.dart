import 'package:flutter/material.dart';
import 'package:jinanam_property_member/dashboard/presentation/pages/widgets/section_header.dart';
import '../../../../core/constants/app_colors.dart';

class BookingsTab extends StatefulWidget {
  const BookingsTab({super.key});

  @override
  State<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<BookingsTab> {
  // 0=All 1=Upcoming 2=Pending 3=Completed
  int _selectedFilter = 0;

  static const List<String> _filters = [
    'All',
    'Upcoming',
    'Pending',
    'Completed',
  ];

  // -------- Static data (from API later) --------
  final List<_Booking> _bookings = const [
    _Booking(
      title: 'Clubhouse – Party Hall',
      date: 'Sat, 22 Nov • 6:00 PM – 10:00 PM',
      status: 'Confirmed',
      statusType: 'upcoming',
      icon: Icons.celebration_rounded,
    ),
    _Booking(
      title: 'Swimming Pool',
      date: 'Sun, 23 Nov • 7:00 AM – 8:00 AM',
      status: 'Pending',
      statusType: 'pending',
      icon: Icons.pool_rounded,
    ),
    _Booking(
      title: 'Tennis Court',
      date: 'Sun, 09 Nov • 8:00 AM – 9:00 AM',
      status: 'Completed',
      statusType: 'completed',
      icon: Icons.sports_tennis_rounded,
    ),
    _Booking(
      title: 'Guest Room – 2 Nights',
      date: '05 Nov – 07 Nov',
      status: 'Completed',
      statusType: 'completed',
      icon: Icons.hotel_rounded,
    ),
  ];

  List<_Booking> get _filteredBookings {
    switch (_selectedFilter) {
      case 1:
        return _bookings.where((b) => b.statusType == 'upcoming').toList();
      case 2:
        return _bookings.where((b) => b.statusType == 'pending').toList();
      case 3:
        return _bookings.where((b) => b.statusType == 'completed').toList();
      default:
        return _bookings;
    }
  }

  int _countFor(int filter) {
    switch (filter) {
      case 1:
        return _bookings.where((b) => b.statusType == 'upcoming').length;
      case 2:
        return _bookings.where((b) => b.statusType == 'pending').length;
      case 3:
        return _bookings.where((b) => b.statusType == 'completed').length;
      default:
        return _bookings.length;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredBookings;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= HEADER =================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              decoration: const BoxDecoration(
                gradient: AppColors.headerGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bookings',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Amenity & facility bookings',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text(
                          'New Booking',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // ================= FILTER CHIPS =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final active = _selectedFilter == i;
                    final count = _countFor(i);
                    return GestureDetector(
                      onTap: () => setState(() => _selectedFilter = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active
                                ? AppColors.primary
                                : AppColors.lightGrey,
                            width: 1.2,
                          ),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.25),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          children: [
                            Text(
                              _filters[i],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: active ? Colors.white : AppColors.black,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: active
                                    ? Colors.white.withOpacity(0.22)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: active ? Colors.white : AppColors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // ================= SECTION TITLE =================
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Text(
                _selectedFilter == 0
                    ? 'All Bookings'
                    : '${_filters[_selectedFilter]} Bookings',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                  letterSpacing: 0.1,
                ),
              ),
            ),

            // ================= LIST =================
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: filtered.isEmpty
                  ? const _EmptyState()
                  : Column(
                      children: filtered
                          .map(
                            (b) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _BookingTile(booking: b),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Data model ----------
class _Booking {
  final String title;
  final String date;
  final String status;
  final String statusType; // upcoming | pending | completed
  final IconData icon;

  const _Booking({
    required this.title,
    required this.date,
    required this.status,
    required this.statusType,
    required this.icon,
  });
}

// ---------- Tile ----------
class _BookingTile extends StatelessWidget {
  final _Booking booking;

  const _BookingTile({required this.booking});

  (Color, Color, Color, Color) get _colors {
    switch (booking.statusType) {
      case 'upcoming':
        return (
          const Color(0xFF16A34A),
          const Color(0xFFDCFCE7),
          const Color(0xFFF59E0B),
          const Color(0xFFFEF3C7),
        );
      case 'pending':
        return (
          const Color(0xFFF59E0B),
          const Color(0xFFFEF3C7),
          const Color(0xFF0EA5E9),
          const Color(0xFFE0F2FE),
        );
      case 'completed':
        return (
          const Color(0xFF64748B),
          const Color(0xFFF1F5F9),
          const Color(0xFF4F46E5),
          const Color(0xFFEEF2FF),
        );
      default:
        return (
          AppColors.grey,
          const Color(0xFFF1F5F9),
          AppColors.primary,
          const Color(0xFFEEF2FF),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusBg, iconColor, iconBg) = _colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(booking.icon, color: iconColor, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  booking.date,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.grey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              booking.status,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Empty state ----------
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      alignment: Alignment.center,
      child: Column(
        children: const [
          Icon(Icons.event_busy_rounded, color: AppColors.grey, size: 48),
          SizedBox(height: 12),
          Text(
            'No bookings in this filter',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
