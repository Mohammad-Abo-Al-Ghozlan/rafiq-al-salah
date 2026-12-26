import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/signature_footer.dart';
import '../../shared/widgets.dart';
import '../about/about_screen.dart';
import '../contact/contact_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, Route<void> Function() route) =>
        ListTile(
          minTileHeight: 60,
          leading: Icon(icon, color: context.colors.accent),
          title: Text(title),
          trailing: Icon(
            AppIcons.forward,
            size: 20,
            color: context.colors.muted,
          ),
          onTap: () => Navigator.of(context).push(route()),
        );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Semantics(
            header: true,
            child: Text(S.more, style: context.type.headlineMedium),
          ),
          const SizedBox(height: Space.l),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Column(
              children: [
                tile(AppIcons.gear, S.settings, SettingsScreen.route),
                tile(AppIcons.envelope, S.contact, ContactScreen.route),
                tile(AppIcons.info, S.about, AboutScreen.route),
              ],
            ),
          ),
          const SignatureFooter(),
        ],
      ),
    );
  }
}
