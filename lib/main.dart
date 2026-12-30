import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'controllers/attendance_controller.dart';
import 'screens/main_shell.dart';
import 'services/database_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.headerBackground,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.navBarBackground,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final controller = AttendanceController(
    databaseService: DatabaseService(),
  );
  await controller.load();

  runApp(OfficeAttendanceApp(controller: controller));
}

class OfficeAttendanceApp extends StatelessWidget {
  final AttendanceController controller;
  final int initialIndex;

  const OfficeAttendanceApp({
    super.key,
    required this.controller,
    this.initialIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Office Attendance',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: MainShell(
        controller: controller,
        initialIndex: initialIndex,
      ),
    );
  }
}
