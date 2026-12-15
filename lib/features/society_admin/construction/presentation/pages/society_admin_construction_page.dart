import 'package:flutter/material.dart';

import '../../../../../dashboard/presentation/pages/construction_updates_page.dart';

class SocietyAdminConstructionPage extends StatelessWidget {
  const SocietyAdminConstructionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConstructionUpdatesPage(societyAdminMode: true);
  }
}
