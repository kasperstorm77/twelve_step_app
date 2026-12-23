import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:google_fonts/google_fonts.dart';
import '../shared/services/locale_provider.dart';
import '../shared/services/app_settings_service.dart';
import '../shared/services/app_switcher_service.dart';
import '../shared/services/all_apps_drive_service.dart';
import '../shared/models/app_entry.dart';
import '../shared/app_identity.dart';
import '../shared/utils/page_transitions.dart';
import '../shared/utils/system_ui.dart';
import '../shared/widgets/newer_data_prompt.dart';
import '../notifications/services/notifications_service.dart';

class AppWidget extends StatefulWidget {
  const AppWidget({super.key});

  @override
  State<AppWidget> createState() => _AppWidgetState();
}

class _AppWidgetState extends State<AppWidget> with WidgetsBindingObserver {
  late LocaleProvider _localeProvider;
  final _drive = AllAppsDriveService.instance;
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    _localeProvider = Modular.get<LocaleProvider>();
    _localeProvider.addListener(_onLocaleChanged);
    WidgetsBinding.instance.addObserver(this);

    _drive.addListener(_askAboutNewerData);
    _askAboutNewerData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _drive.removeListener(_askAboutNewerData);
    _localeProvider.removeListener(_onLocaleChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // When app resumes from background, check if we should switch to morning ritual
    if (state == AppLifecycleState.resumed) {
      _checkMorningRitualAutoLoad();
      NotificationsService.followDeviceTimeZone();
      _drive.resume();
      return;
    }

    // Leaving the foreground. A debounced upload is only a 1000 ms timer, and
    // the OS can suspend us before it fires — which is what happens when a
    // morning ritual ends and the phone goes straight into a pocket. Flush it
    // rather than lose the write. Best-effort: if the process dies first,
    // the change is remembered as unsent and goes at the next start.
    _drive.flushPendingUpload();
  }

  void _checkMorningRitualAutoLoad() async {
    // Only force morning ritual once per day
    if (AppSettingsService.shouldForceMorningRitual()) {
      final currentAppId = AppSwitcherService.getSelectedAppId();
      if (currentAppId != AvailableApps.morningRitual) {
        if (kDebugMode) {
          print(
            'AppWidget: Within morning ritual window (first time today), switching to morning ritual',
          );
        }
        await AppSwitcherService.setSelectedAppId(AvailableApps.morningRitual);
        await AppSettingsService.markMorningRitualForced();
        // Trigger rebuild to show morning ritual
        if (mounted) setState(() {});
      } else {
        // Already on morning ritual, just mark as forced
        await AppSettingsService.markMorningRitualForced();
      }
    }
  }

  void _onLocaleChanged() {
    setState(() {
      // Trigger rebuild when locale changes
    });
  }

  /// Shows the question each time the service finds newer data in Drive: at
  /// start-up, or later when there was no connection then.
  void _askAboutNewerData() {
    if (!_drive.uploadsBlocked) {
      _asked = false;
      return;
    }
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final page = Modular.routerDelegate.navigatorKey.currentContext;
      if (page != null && page.mounted) showNewerDataPrompt(page);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: appDisplayName,
      debugShowCheckedModeBanner: false,
      locale: _localeProvider.locale,
      supportedLocales: const [Locale('en'), Locale('da')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        primarySwatch: Colors.blue,
        pageTransitionsTheme: appPageTransitions,
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: appSystemOverlayStyle,
        ),
      ),
      routerConfig: Modular.routerConfig,
    );
  }
}
