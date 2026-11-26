import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';

import 'invite_visitor_page.dart';

class VisitorsTab extends StatefulWidget {
  const VisitorsTab({super.key});

  @override
  State<VisitorsTab> createState() => _VisitorsTabState();
}

class _VisitorsTabState extends State<VisitorsTab> {
  // 0=All 1=Inside 2=Expected 3=Exited
  int _filter = 0;

  static const List<String> _filters = ['All', 'Inside', 'Expected', 'Exited'];

  final List<_Visitor> _visitors = const [
    _Visitor(
      name: 'Rahul Sharma',
      purpose: 'Guest',
      time: 'Today, 4:30 PM',
      status: 'Inside',
      statusType: 'inside',
    ),
    _Visitor(
      name: 'Delivery – Amazon',
      purpose: 'Delivery',
      time: 'Today, 2:15 PM',
      status: 'Expected',
      statusType: 'expected',
    ),
    _Visitor(
      name: 'Priya Verma',
      purpose: 'Family',
      time: 'Yesterday, 6:00 PM',
      status: 'Exited',
      statusType: 'exited',
    ),
    _Visitor(
      name: 'Plumber – Ramesh',
      purpose: 'Service',
      time: '18 Nov, 11:00 AM',
      status: 'Exited',
      statusType: 'exited',
    ),
    _Visitor(
      name: 'Swiggy – Order #2481',
      purpose: 'Delivery',
      time: '17 Nov, 8:20 PM',
      status: 'Exited',
      statusType: 'exited',
    ),
  ];

  List<_Visitor> get _filtered {
    if (_filter == 0) return _visitors;
    final key = _filters[_filter].toLowerCase();
    return _visitors.where((v) => v.statusType == key).toList();
  }

  int _countFor(int i) {
    if (i == 0) return _visitors.length;
    final key = _filters[i].toLowerCase();
    return _visitors.where((v) => v.statusType == key).length;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 20,
        title: const Text(
          'Visitors',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= INVITE BUTTON =================
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InviteVisitorPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text(
                    'Invite New Visitor',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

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
                    final active = _filter == i;
                    return GestureDetector(
                      onTap: () => setState(() => _filter = i),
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
                                    : AppColors.slateTint,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_countFor(i)}',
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

            // ================= LIST =================
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Text(
                _filter == 0 ? 'All Visitors' : '${_filters[_filter]} Visitors',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                  letterSpacing: 0.1,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: filtered.isEmpty
                  ? const _EmptyState()
                  : Column(
                      children: filtered
                          .map((v) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _VisitorTile(visitor: v),
                              ))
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
class _Visitor {
  final String name;
  final String purpose;
  final String time;
  final String status;
  final String statusType; // inside | expected | exited

  const _Visitor({
    required this.name,
    required this.purpose,
    required this.time,
    required this.status,
    required this.statusType,
  });
}

// ---------- Tile ----------
class _VisitorTile extends StatelessWidget {
  final _Visitor visitor;
  const _VisitorTile({required this.visitor});

  (Color, Color, Color, Color) get _colors {
    switch (visitor.statusType) {
      case 'inside':
        return (
          AppColors.iconGreen,
          AppColors.greenTint,
          AppColors.primary,
          AppColors.primaryTint,
        );
      case 'expected':
        return (
          AppColors.iconAmber,
          AppColors.amberTint,
          AppColors.iconBlue,
          AppColors.blueTint,
        );
      case 'exited':
        return (
          AppColors.iconSlate,
          AppColors.slateTint,
          AppColors.iconPurple,
          AppColors.purpleTint,
        );
      default:
        return (
          AppColors.grey,
          AppColors.slateTint,
          AppColors.primary,
          AppColors.primaryTint,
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
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.person_rounded, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visitor.name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${visitor.purpose} • ${visitor.time}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.grey,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              visitor.status,
              style: TextStyle(
                fontSize: 11,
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
          Icon(Icons.people_outline_rounded, color: AppColors.grey, size: 48),
          SizedBox(height: 12),
          Text(
            'No visitors in this filter',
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
