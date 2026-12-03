import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_destinations.dart';
import '../../core/widgets/module_placeholder_view.dart';

class ProcessesPage extends StatelessWidget {
  const ProcessesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ModulePlaceholderView(
      destination: AppDestinations.processes,
    );
  }
}
