import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'config/game_config.dart';
import 'data/background_photo.dart';
import 'data/player_profile.dart';
import 'ui/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  final profile = await PlayerProfile.load();
  String? startupMessage;
  try {
    final recovered = await recoverBackgroundPhoto();
    if (recovered != null) await profile.setPhoto(recovered);
  } catch (_) {
    startupMessage = profile.language.text(
      'Не удалось восстановить выбранное фото. Выберите его снова.',
      'Could not restore your photo. Please select it again.',
    );
  }
  runApp(HoopFlickApp(profile: profile, startupMessage: startupMessage));
}

class HoopFlickApp extends StatefulWidget {
  const HoopFlickApp({
    super.key,
    this.debugInput = GameConfig.debugInput,
    this.profile,
    this.startupMessage,
  });

  final bool debugInput;
  final PlayerProfile? profile;
  final String? startupMessage;

  @override
  State<HoopFlickApp> createState() => _HoopFlickAppState();
}

class _HoopFlickAppState extends State<HoopFlickApp> {
  late final _profile = widget.profile ?? PlayerProfile();

  @override
  void dispose() {
    if (widget.profile == null) _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _profile,
    builder: (context, child) => MaterialApp(
      title: 'Lactus',
      debugShowCheckedModeBanner: false,
      locale: Locale(_profile.language.name),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF762E)),
        scaffoldBackgroundColor: const Color(GameConfig.backgroundColor),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: const Color(GameConfig.textColor),
          displayColor: const Color(GameConfig.textColor),
        ),
      ),
      home: GameScreen(
        debugInput: widget.debugInput,
        profile: _profile,
        startupMessage: widget.startupMessage,
      ),
    ),
  );
}
