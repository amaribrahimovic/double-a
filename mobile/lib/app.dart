import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/core/di/app_bindings.dart';
import 'app/core/styles/app_text_style.dart';
import 'app/core/styles/colors.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'flavors.dart';

/// Root of the widget tree. Uses [GetMaterialApp] so routing, DI bindings and
/// snackbars/dialogs all flow through GetX. The Overtone theme is warm cream
/// with a coral accent (see DESIGN.md).
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: F.appName,
      debugShowCheckedModeBanner: !F.isProd,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          surface: AppColors.background,
        ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: AppColors.primary,
          selectionColor: AppColors.primary.withValues(alpha: 0.25),
          selectionHandleColor: AppColors.primary,
        ),
        splashColor: AppColors.primary.withValues(alpha: 0.08),
        highlightColor: AppColors.primary.withValues(alpha: 0.05),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleTextStyle: AppTextStyle.appBarTitle,
        ),
      ),
      initialBinding: AppBindings(),
      initialRoute: Routes.script,
      getPages: AppPages.pages,
    );
  }
}
