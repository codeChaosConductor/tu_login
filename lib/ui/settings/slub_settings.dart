import 'package:material_ui/material_ui.dart';
import 'package:tu_login/core/secure_local_storage.dart';
import 'package:tu_login/strings.dart' as strings;
import 'package:settings_ui/settings_ui.dart';
import 'package:tu_login/ui/settings/settings_shared_actions.dart';

class SlubSettings extends StatefulWidget {
  const SlubSettings({super.key});

  @override
  State<SlubSettings> createState() => _SlubSettingsState();
}

class _SlubSettingsState extends State<SlubSettings> {
  String tuEmail = '';
  String slubPassword = '';

  @override
  void initState() {
    super.initState();

    _loadData();
  }

  Future<void> _loadData() async {
    tuEmail = await SecureLocalStorage.getString(
      strings.prefsTuEmailKey,
      'nicht angegeben',
    );
    slubPassword = await SecureLocalStorage.getString(
      strings.prefsSlubPasswordKey,
      'nicht angegeben',
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Color backgroundColor = Theme.of(context).colorScheme.surface;
    return Scaffold(
      appBar: AppBar(title: const Text('SLUB Anmeldedaten'), centerTitle: true),
      body: SettingsList(
        darkTheme: SettingsThemeData(
          settingsListBackground: backgroundColor,
          settingsSectionBackground: backgroundColor,
          leadingIconsColor: Theme.of(context).colorScheme.primary,
        ),
        sections: [
          SettingsSection(
            tiles: [
              SettingsTile(
                leading: const Icon(Icons.person),
                title: const Text('TU E-Mail'),
                value: Text(tuEmail),
                onPressed: (context) => showTextDialog(
                  context: context,
                  title: 'TU E-Mail Adresse',
                  isPassword: false,
                  onSubmitted: (newValue) => {
                    SecureLocalStorage.setString(
                      strings.prefsTuEmailKey,
                      newValue,
                    ),
                    setState(() {
                      tuEmail = newValue;
                    }),
                  },
                ),
              ),
              SettingsTile(
                leading: const Icon(Icons.lock),
                title: const Text('Passwort'),
                onPressed: (context) => showTextDialog(
                  context: context,
                  title: 'SLUB Passwort',
                  isPassword: true,
                  onSubmitted: (newValue) => {
                    SecureLocalStorage.setString(
                      strings.prefsSlubPasswordKey,
                      newValue,
                    ),
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
