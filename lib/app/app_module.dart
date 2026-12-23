import 'package:material_ui/material_ui.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../shared/services/locale_provider.dart';
import '../shared/services/data_refresh_service.dart';
import '../shared/pages/app_router.dart';

class AppModule extends Module {
  @override
  void binds(Injector i) {
    // Shared services - singleton instances
    i.addSingleton<LocaleProvider>(LocaleProvider.new);
    i.addSingleton<DataRefreshService>(DataRefreshService.new);
  }

  @override
  void routes(RouteManager r) {
    r.child('/', child: (context) => const AppHomePage());
  }
}

// Simple wrapper for locale management and routing
class AppHomePage extends StatelessWidget {
  const AppHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final dataRefreshService = Modular.get<DataRefreshService>();

    return ValueListenableBuilder(
      valueListenable: dataRefreshService.revision,
      // A new key builds the open tool anew. Hive numbers its records anew after
      // a restore, so a page that kept the old number of the entry being edited
      // would save over another entry. Dialogs and pages on top of the tool stay
      // open: they find their record by its id when they save.
      builder: (context, revision, _) => AppRouter(key: ValueKey(revision)),
    );
  }
}
