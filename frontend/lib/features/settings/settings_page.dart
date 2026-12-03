import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_destinations.dart';
import '../../core/widgets/module_placeholder_view.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ModulePlaceholderView(
      destination: AppDestinations.settings,
    );
  }
}
