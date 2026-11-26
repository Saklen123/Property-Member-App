import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class ConstructionUpdatesPage extends StatefulWidget {
  const ConstructionUpdatesPage({super.key});

  @override
  State<ConstructionUpdatesPage> createState() =>
      _ConstructionUpdatesPageState();
}

class _ConstructionUpdatesPageState extends State<ConstructionUpdatesPage>
    with TickerProviderStateMixin {
  late final AnimationController _progressController;
  late final Animation<double> _progressAnim;

  static const double _targetProgress = 0.62;

  /// One controller per timeline item for a staggered reveal.
  late final List<AnimationController> _itemControllers;

  /// Timeline updates — ordered OLDEST (first) → NEWEST (last).
  static const List<_UpdateData> _updates = [
    _UpdateData(
      title: 'Excavation started',
      description:
          'Site excavation and ground preparation began for the extension.',
      date: '05 Nov 2026',
      status: 'Completed',
    ),
    _UpdateData(
      title: 'Foundation work completed',
      description:
          'Concrete foundation laid and cured. Ready for structural work.',
      date: '10 Nov 2026',
      status: 'Completed',
    ),
    _UpdateData(
      title: 'Electrical wiring in progress',
      description:
          'Wiring on the ground floor is being installed by the contractor.',
      date: 'Yesterday, 4:15 PM',
      status: 'In Progress',
    ),
    _UpdateData(
      title: 'Roof structure completed',
      description:
          'The main roof framework of the clubhouse extension is finished.',
      date: 'Today, 10:30 AM',
      status: 'Completed',
    ),
  ];

  @override
  void initState() {
    super.initState();

    // Progress bar animation
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _progressAnim = Tween<double>(begin: 0, end: _targetProgress).animate(
      CurvedAnimation(
        parent: _progressController,
        curve: Curves.easeOutCubic,
      ),
    );
    _progressController.forward();

    // Staggered timeline item animations
    _itemControllers = List.generate(
      _updates.length,
      (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 450),
      ),
    );

    for (int i = 0; i < _itemControllers.length; i++) {
      Future.delayed(Duration(milliseconds: 250 + i * 180), () {
        if (mounted) _itemControllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    for (final c in _itemControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        title: const Text(
          'Construction Updates',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= CURRENT STATUS CARD =================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.headerGradient,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.construction_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tower 3 - Clubhouse Extension',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Started 05 Nov 2026',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white.withOpacity(0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  AnimatedBuilder(
                    animation: _progressAnim,
                    builder: (context, _) {
                      final percent = (_progressAnim.value * 100).round();
                      return Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              children: [
                                Container(
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                FractionallySizedBox(
                                  widthFactor: _progressAnim.value,
                                  child: Container(
                                    height: 10,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Colors.white,
                                          Color(0xFFE0E7FF),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.white.withOpacity(0.5),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$percent% completed',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Est. 28 Dec 2026',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Updates Timeline',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
                letterSpacing: 0.1,
              ),
            ),

            const SizedBox(height: 12),

            // ================= TIMELINE (oldest → newest) =================
            Column(
              children: List.generate(_updates.length, (i) {
                final update = _updates[i];
                final isLast = i == _updates.length - 1;
                return AnimatedBuilder(
                  animation: _itemControllers[i],
                  builder: (context, child) {
                    final t = _itemControllers[i].value;
                    return Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, 10 * (1 - t)),
                        child: child,
                      ),
                    );
                  },
                  child: _UpdateItem(
                    title: update.title,
                    description: update.description,
                    date: update.date,
                    status: update.status,
                    statusColor: update.status == 'Completed'
                        ? AppColors.iconGreen
                        : AppColors.iconAmber,
                    statusBg: update.status == 'Completed'
                        ? AppColors.greenTint
                        : AppColors.amberTint,
                    isFirst: i == 0,
                    isLast: isLast,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Data ----------
class _UpdateData {
  final String title;
  final String description;
  final String date;
  final String status;

  const _UpdateData({
    required this.title,
    required this.description,
    required this.date,
    required this.status,
  });
}

// ---------- Timeline item ----------
class _UpdateItem extends StatelessWidget {
  final String title;
  final String description;
  final String date;
  final String status;
  final Color statusColor;
  final Color statusBg;
  final bool isFirst;
  final bool isLast;

  const _UpdateItem({
    required this.title,
    required this.description,
    required this.date,
    required this.status,
    required this.statusColor,
    required this.statusBg,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline column
          SizedBox(
            width: 24,
            child: Column(
              children: [
                if (!isFirst)
                  Container(height: 8, width: 2, color: AppColors.lightGrey)
                else
                  const SizedBox(height: 8),
                Container(
                  height: 12,
                  width: 12,
                  decoration: BoxDecoration(
                    color: statusBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: statusColor, width: 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.lightGrey,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.black,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.grey,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
