import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'events_screen.dart';
import 'live_screen.dart';
import 'summary_screen.dart';

/// Root screen holding the 3 bottom tabs and alert feedback settings (sound, vibration).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _soundEnabled = true;
  bool _vibrateEnabled = true;
  bool _prefsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _soundEnabled = prefs.getBool('alert_sound') ?? true;
      _vibrateEnabled = prefs.getBool('alert_vibrate') ?? true;
      _prefsLoaded = true;
    });
  }

  Future<void> _openSettingsDialog() async {
    bool tempSound = _soundEnabled;
    bool tempVibrate = _vibrateEnabled;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Alert Settings'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Banner always shows during an alert.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Alert Sounds (Start & End)'),
                    value: tempSound,
                    onChanged: (v) => setDialogState(() => tempSound = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vibration'),
                    value: tempVibrate,
                    onChanged: (v) => setDialogState(() => tempVibrate = v),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('alert_sound', tempSound);
                    await prefs.setBool('alert_vibrate', tempVibrate);

                    if (!mounted) return;
                    setState(() {
                      _soundEnabled = tempSound;
                      _vibrateEnabled = tempVibrate;
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_prefsLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // IndexedStack keeps the WebSocket alive on the Live tab even while viewing Charts or Alerts.
    final pages = [
      LiveScreen(
        soundEnabled: _soundEnabled,
        vibrateEnabled: _vibrateEnabled,
      ),
      const SummaryScreen(),
      const EventsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Posture Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Alert Settings',
            onPressed: _openSettingsDialog,
          ),
        ],
      ),
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sensors), label: 'Live'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Charts'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Alerts'),
        ],
      ),
    );
  }
}