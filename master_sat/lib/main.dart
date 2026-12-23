import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'channel_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(MasterSatApp(initialLanguage: prefs.getString('app_language')));
}

class MasterSatApp extends StatefulWidget {
  const MasterSatApp({super.key, this.initialLanguage});
  final String? initialLanguage;

  @override
  State<MasterSatApp> createState() => _MasterSatAppState();
}

class _MasterSatAppState extends State<MasterSatApp> {
  String? language;

  @override
  void initState() {
    super.initState();
    language = widget.initialLanguage;
  }

  Future<void> _saveFirstLanguage(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', value);
    if (mounted) setState(() => language = value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MASTER SAT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF173B63)).copyWith(
          primary: const Color(0xFF173B63),
          secondary: const Color(0xFFE6A23C),
          surface: const Color(0xFFF7F8FA),
        ),
        scaffoldBackgroundColor: const Color(0xFFEEF1F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF173B63),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
          ),
        ),
      ),
      home: language == null
          ? FirstLaunchLanguagePage(onSelected: _saveFirstLanguage)
          : const HomePage(),
    );
  }
}

class Satellite {
  const Satellite(this.name, this.position, this.longitude, {this.note = ''});
  final String name;
  final String position;
  final double longitude;
  final String note;
}

const satellites = <Satellite>[
  Satellite('Türksat', '42.0°E', 42.0, note: 'Позиция пользователя — частоты будут добавлены после проверки.'),
  Satellite('Al Yah 1', '52.5°E', 52.5, note: 'Позиция пользователя — частоты будут добавлены после проверки.'),
  Satellite('Express 80', '80.0°E', 80.0, note: 'Позиция пользователя — частоты будут добавлены после проверки.'),
  Satellite('NSS 12', '57.0°E', 57.0),
  Satellite('Eutelsat 36E', '36.0°E', 36.0),
  Satellite('Hotbird', '13.0°E', 13.0),
  Satellite('Astra 4A', '4.8°E', 4.8),
  Satellite('ABS-2', '75.0°E', 75.0),
  Satellite('Yamal 401', '90.0°E', 90.0),
];

class PointingResult {
  const PointingResult(this.azimuth, this.elevation);
  final double azimuth;
  final double elevation;
}

double calculateLnbSkew(double latitude, double longitude, double satelliteLongitude) {
  // Геометрический угол поворота поляризации; знак зависит от того, с какой стороны смотреть на конвертер.
  final lat = latitude * math.pi / 180;
  final delta = (satelliteLongitude - longitude) * math.pi / 180;
  if (lat.abs() < 0.000001) return 0;
  return math.atan2(math.sin(delta), math.tan(lat)) * 180 / math.pi;
}

PointingResult calculatePointing(double latitude, double longitude, double satelliteLongitude) {
  const earthToOrbit = 0.15127; // Earth radius / geostationary orbit radius
  final lat = latitude * math.pi / 180;
  final delta = (satelliteLongitude - longitude) * math.pi / 180;
  final east = math.sin(delta);
  final north = -math.sin(lat) * math.cos(delta);
  final up = math.cos(lat) * math.cos(delta) - earthToOrbit;
  var azimuth = math.atan2(east, north) * 180 / math.pi;
  if (azimuth < 0) azimuth += 360;
  final elevation = math.atan2(up, math.sqrt(east * east + north * north)) * 180 / math.pi;
  return PointingResult(azimuth, elevation);
}

String compassLabel(double degrees) {
  const labels = ['С', 'СВ', 'В', 'ЮВ', 'Ю', 'ЮЗ', 'З', 'СЗ'];
  return labels[((degrees % 360) / 45).round() % 8];
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Satellite selectedSatellite = satellites.first;
  Position? position;
  double? heading;
  bool locating = false;
  String? locationError;
  StreamSubscription<CompassEvent>? compassSubscription;

  @override
  void initState() {
    super.initState();
    compassSubscription = FlutterCompass.events?.listen((event) {
      if (mounted) setState(() => heading = event.heading);
    });
    _getLocation();
  }

  @override
  void dispose() {
    compassSubscription?.cancel();
    super.dispose();
  }

  Future<void> _getLocation() async {
    setState(() {
      locating = true;
      locationError = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Включи геолокацию (GPS) в телефоне.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Разреши MASTER SAT доступ к местоположению.');
      }
      final result = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (mounted) setState(() => position = result);
    } catch (e) {
      if (mounted) setState(() => locationError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final point = position == null
        ? null
        : calculatePointing(position!.latitude, position!.longitude, selectedSatellite.longitude);
    final difference = point == null || heading == null
        ? null
        : ((point.azimuth - heading! + 540) % 360) - 180;
    final lnbSkew = position == null
        ? null
        : calculateLnbSkew(position!.latitude, position!.longitude, selectedSatellite.longitude);

    return Scaffold(
      appBar: AppBar(
        title: const Text('MASTER SAT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1, color: Color(0xFFFFB547))),
        actions: [
          IconButton(onPressed: _getLocation, tooltip: 'Обновить GPS', icon: const Icon(Icons.my_location)),
          IconButton(tooltip: 'Настройки приложения', icon: const Icon(Icons.settings), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsPage()))),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF142B55), Color(0xFF3478F6)]),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ПОМОЩНИК МОНТАЖНИКА', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
              SizedBox(height: 8),
              Text('Наведи антенну\nточно на спутник', style: TextStyle(color: Colors.white, fontSize: 25, height: 1.15, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('GPS • Компас • Расчёт углов', style: TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Выбери спутник', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 9),
          DropdownButtonFormField<Satellite>(
            value: selectedSatellite,
            isExpanded: true,
            decoration: const InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder(), prefixIcon: Icon(Icons.satellite_alt)),
            items: satellites.map((s) => DropdownMenuItem(value: s, child: Text('${s.name}  •  ${s.position}'))).toList(),
            onChanged: (value) => setState(() => selectedSatellite = value ?? satellites.first),
          ),
          const SizedBox(height: 18),
          if (locating) const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (position == null)
            _messageCard(locationError ?? 'Нужно определить местоположение телефона.', onPressed: _getLocation)
          else ...[
            Row(children: [
              Expanded(child: _metricCard('АЗИМУТ', '${point!.azimuth.toStringAsFixed(1)}°', 'От севера по часовой стрелке', Icons.explore)),
              const SizedBox(width: 10),
              Expanded(child: _metricCard('УГОЛ МЕСТА', '${point.elevation.toStringAsFixed(1)}°', 'Наклон антенны вверх', Icons.height)),
            ]),
            const SizedBox(height: 10),
            _metricCard('ПОВОРОТ LNB', '${lnbSkew!.toStringAsFixed(1)}°', 'Начальный расчёт угла поляризации. Направление зависит от стороны обзора конвертера.', Icons.tune),
            const SizedBox(height: 10),
            _metricCard('ВАШИ КООРДИНАТЫ', '${position!.latitude.toStringAsFixed(5)}, ${position!.longitude.toStringAsFixed(5)}', 'Точность GPS: примерно ${position!.accuracy.toStringAsFixed(0)} м', Icons.location_on_outlined),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('КОМПАС', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 12),
                Center(
                  child: SizedBox(
                    width: 190, height: 190,
                    child: Stack(alignment: Alignment.center, children: [
                      Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFCBD5E8), width: 2))),
                      const Positioned(top: 7, child: Text('С', style: TextStyle(fontWeight: FontWeight.bold))),
                      const Positioned(bottom: 7, child: Text('Ю')),
                      const Positioned(left: 9, child: Text('З')),
                      const Positioned(right: 9, child: Text('В')),
                      if (heading != null)
                        Transform.rotate(
                          angle: -heading! * math.pi / 180,
                          child: const Icon(Icons.navigation, size: 110, color: Color(0xFF2457D6)),
                        )
                      else
                        const Icon(Icons.explore_off, size: 70, color: Colors.grey),
                      Container(width: 12, height: 12, decoration: const BoxDecoration(color: Color(0xFF142B55), shape: BoxShape.circle)),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
                Center(child: Text(heading == null ? 'Компас недоступен на устройстве' : 'Телефон: ${heading!.toStringAsFixed(0)}° ${compassLabel(heading!)}', style: const TextStyle(fontWeight: FontWeight.w600))),
                if (difference != null) ...[
                  const SizedBox(height: 8),
                  Center(child: Text(difference.abs() < 3 ? 'Направление почти совпадает' : difference > 0 ? 'Поверни телефон вправо на ${difference.abs().toStringAsFixed(0)}°' : 'Поверни телефон влево на ${difference.abs().toStringAsFixed(0)}°', style: const TextStyle(color: Color(0xFF173B63), fontWeight: FontWeight.bold))),
                ],
              ]),
            ),
          ],
          const SizedBox(height: 18),
          const Text('Дополнительные инструменты', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          _featureTile(Icons.menu_book, 'Инструкция по установке антенны', 'Пошаговая настройка азимута, наклона и конвертера', true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlignmentGuidePage(satellite: selectedSatellite, position: position)))),
          _featureTile(Icons.view_in_ar, 'Камера и наведение на небе', 'AR-наведение добавим отдельным этапом после проверки компаса', false),
          _featureTile(Icons.list_alt, 'Частоты и список каналов', 'Поиск, группировка по частотам и отправка клиенту', true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChannelCatalogPage()))),
          _featureTile(Icons.tune, 'Настройка конвертера LNB', 'Угол поворота уже рассчитывается выше', false),
          const SizedBox(height: 14),
          const Text('Важно: телефон рассчитывает направление и углы, но не принимает спутниковый сигнал. Для точного поиска максимального качества сигнала нужен спутниковый измеритель или совместимый ресивер. Компас может требовать калибровки и вдали от металла.', style: TextStyle(color: Colors.black54, fontSize: 12)),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _metricCard(String title, String value, String subtitle, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFFFB547)),
      const SizedBox(height: 10),
      Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.black54)),
    ]),
  );

  Widget _messageCard(String message, {required VoidCallback onPressed}) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
      const Icon(Icons.location_searching, size: 38, color: Color(0xFF173B63)),
      const SizedBox(height: 8),
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: onPressed, icon: const Icon(Icons.gps_fixed), label: const Text('Определить местоположение')),
    ])),
  );

  Widget _featureTile(IconData icon, String title, String subtitle, bool active, {VoidCallback? onTap}) => Card(
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(backgroundColor: const Color(0xFFE8EEFF), child: Icon(icon, color: const Color(0xFF173B63))),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: Icon(active ? Icons.chevron_right : Icons.lock_clock, color: Colors.grey),
    ),
  );
}


class AlignmentGuidePage extends StatefulWidget {
  const AlignmentGuidePage({super.key, required this.satellite, required this.position});
  final Satellite satellite;
  final Position? position;

  @override
  State<AlignmentGuidePage> createState() => _AlignmentGuidePageState();
}

class _AlignmentGuidePageState extends State<AlignmentGuidePage> {
  final clampDiameter = TextEditingController(text: '40');
  @override
  void dispose() { clampDiameter.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = widget.position;
    final pointing = p == null ? null : calculatePointing(p.latitude, p.longitude, widget.satellite.longitude);
    final skew = p == null ? null : calculateLnbSkew(p.latitude, p.longitude, widget.satellite.longitude);
    final diameter = double.tryParse(clampDiameter.text.replaceAll(',', '.'));
    final arcMm = diameter == null || diameter <= 0 || skew == null ? null : math.pi * diameter * skew.abs() / 360;
    return Scaffold(
      appBar: AppBar(title: const Text('Инструкция по установке')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.satellite.name + ' • ' + widget.satellite.position, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (pointing == null) const Text('Сначала включи GPS на главном экране, чтобы рассчитать углы для твоего места установки.')
          else ...[
            _guideValue('Азимут', '${pointing.azimuth.toStringAsFixed(1)}°', 'Направление от истинного севера по часовой стрелке. Компас телефона может иметь погрешность.'),
            _guideValue('Угол места', '${pointing.elevation.toStringAsFixed(1)}°', 'Наклон антенны вверх относительно горизонта. Проверь шкалу кронштейна: она может показывать смещение, а не точный угол луча.'),
            _guideValue('Поворот LNB', '${skew!.toStringAsFixed(1)}°', 'Начальный расчёт поляризации. Видимое направление поворота зависит от того, с какой стороны смотришь на конвертер.'),
          ],
        ]))),
        const Text('Порядок установки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _guideStep('1', 'Закрепи кронштейн', 'Установи его на прочную поверхность и выставь строго вертикально по уровню. Если мачта наклонена, расчётные углы будут неточными.'),
        _guideStep('2', 'Выставь угол наклона', 'По шкале кронштейна выставь рассчитанный угол как начальную точку. Учитывай инструкцию производителя антенны.'),
        _guideStep('3', 'Поверни антенну по азимуту', 'Ориентируйся по компасу вдали от металла, магнитов и автомобиля. Медленно поворачивай антенну вокруг мачты.'),
        _guideStep('4', 'Настрой конвертер LNB', 'Поверни конвертер на рассчитанный угол. Сначала ориентируйся на градусы, а затем точно подстрой по качеству сигнала.'),
        _guideStep('5', 'Найди максимум сигнала', 'На ресивере открой шкалу КАЧЕСТВА, а не только УРОВНЯ. Очень маленькими движениями по горизонтали, вертикали и повороту LNB добейся максимального качества, затем затяни крепления.'),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Перевод поворота LNB в миллиметры', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          const Text('Это длина дуги по окружности зажима, а не универсальное расстояние на любом конвертере. Измерь диаметр в месте поворота.'),
          const SizedBox(height: 10),
          TextField(controller: clampDiameter, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Диаметр зажима, мм', border: OutlineInputBorder()), onChanged: (_) => setState(() {})),
          const SizedBox(height: 8),
          Text(arcMm == null ? 'Сначала включи GPS и проверь диаметр зажима.' : 'Расчётная дуга: ${arcMm.toStringAsFixed(1)} мм на ${skew!.abs().toStringAsFixed(1)}°', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173B63))),
        ]))),
        const SizedBox(height: 12),
        const Text('Важно: расчёт даёт стартовое положение, а не гарантирует приём. Реальная настройка зависит от точности координат, вертикальности мачты, формы антенны, препятствий и точной орбитальной позиции. Финальный результат всегда проверяй по качеству сигнала на ресивере или спутниковом измерителе.', style: TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
    );
  }

  Widget _guideValue(String label, String value, String help) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.w600)), Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF173B63)))]),
      Text(help, style: const TextStyle(fontSize: 12, color: Colors.black54)),
    ]),
  );

  Widget _guideStep(String number, String title, String body) => Card(
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFE8EEFF), child: Text(number, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173B63)))),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(body)),
    ),
  );
}

class AppSettingsPage extends StatefulWidget {
  const AppSettingsPage({super.key});
  @override
  State<AppSettingsPage> createState() => _AppSettingsPageState();
}

class _AppSettingsPageState extends State<AppSettingsPage> {
  String language = 'Русский';
  bool showDegrees = true;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Настройки приложения')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.language), title: const Text('Язык приложения'), subtitle: const Text('Выбор языка интерфейса'), trailing: DropdownButton<String>(value: language, items: const ['Русский', 'Тоҷикӣ', 'English'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => language = v ?? language))),
        const Divider(height: 1),
        SwitchListTile(secondary: const Icon(Icons.straighten), title: const Text('Показывать углы в градусах'), value: showDegrees, onChanged: (v) => setState(() => showDegrees = v)),
      ])),
      const Card(child: ListTile(leading: Icon(Icons.explore), title: Text('Калибровка компаса'), subtitle: Text('Вдали от металла медленно опиши телефоном несколько восьмёрок. Сними магнитный чехол и повтори, если направление скачет.'))),
      const Card(child: ListTile(leading: Icon(Icons.info_outline), title: Text('MASTER SAT'), subtitle: Text('Помощник настройки спутниковой антенны. Версия 0.1.0'))),
      const Padding(padding: EdgeInsets.all(12), child: Text('Выбор языка будет полностью применён ко всем экранам после подключения переводов. Сейчас список языков подготовлен, но интерфейс остаётся на русском.', style: TextStyle(fontSize: 12, color: Colors.black54))),
    ]),
  );
}


class FirstLaunchLanguagePage extends StatelessWidget {
  const FirstLaunchLanguagePage({super.key, required this.onSelected});
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFEEF1F5),
    body: SafeArea(child: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.satellite_alt, size: 64, color: Color(0xFF173B63)),
        const SizedBox(height: 18),
        const Text('MASTER SAT', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Color(0xFF173B63))),
        const SizedBox(height: 10),
        const Text('Выберите язык / Забонро интихоб кунед / Choose your language', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 22),
        _languageButton(context, 'Русский', 'Русский'),
        const SizedBox(height: 10),
        _languageButton(context, 'Тоҷикӣ', 'Тоҷикӣ'),
        const SizedBox(height: 10),
        _languageButton(context, 'English', 'English'),
        const SizedBox(height: 14),
        const Text('Этот выбор появится только при первом запуске. Изменить язык позже можно будет в настройках.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 12)),
      ]),
    ))),
  );

  Widget _languageButton(BuildContext context, String label, String value) => SizedBox(
    width: double.infinity,
    child: FilledButton(onPressed: () => onSelected(value), child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(label, style: const TextStyle(fontSize: 17)),
    )),
  );
}
