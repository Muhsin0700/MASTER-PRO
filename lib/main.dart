import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MasterProApp());

class MasterProApp extends StatelessWidget {
  const MasterProApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'MASTER-PRO',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B57)),
          scaffoldBackgroundColor: const Color(0xFFF5F7F6),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        home: const CalculatorHome(),
      );
}

enum AppLanguage { ru, tj, en }

class CalculatorHome extends StatefulWidget {
  const CalculatorHome({super.key});

  @override
  State<CalculatorHome> createState() => _CalculatorHomeState();
}

class _CalculatorHomeState extends State<CalculatorHome> {
  AppLanguage language = AppLanguage.ru;
  int selected = 0;
  final lengthController = TextEditingController();
  final widthController = TextEditingController();
  final heightController = TextEditingController(text: '2.7');
  final coatsController = TextEditingController(text: '2');
  final normController = TextEditingController(text: '1.2');
  final openingsController = TextEditingController(text: '0');
  int surface = 0; // 0 walls, 1 floor, 2 ceiling
  final plankLengthController = TextEditingController(text: '1.2');
  final plankWidthController = TextEditingController(text: '0.19');
  int laminateLayout = 0;
  double? laminateWaste;
  double? result;
  double? calculatedArea;
  bool loadingProjects = true;
  List<Map<String, dynamic>> projects = [];

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    lengthController.dispose();
    widthController.dispose();
    heightController.dispose();
    coatsController.dispose();
    normController.dispose();
    openingsController.dispose();
    plankLengthController.dispose();
    plankWidthController.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('master_pro_projects');
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        projects = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }
    } catch (_) {
      projects = [];
    }
    if (mounted) setState(() => loadingProjects = false);
  }

  Future<void> _saveProjects() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('master_pro_projects', jsonEncode(projects));
  }

  String tr(String ru, String tj, String en) {
    switch (language) {
      case AppLanguage.ru:
        return ru;
      case AppLanguage.tj:
        return tj;
      case AppLanguage.en:
        return en;
    }
  }

  List<String> get materials => [
        tr('Шпаклёвка', 'Шпаклёвка', 'Wall putty'),
        tr('Краска', 'Ранг', 'Paint'),
        tr('Плиточный клей', 'Ширеши сафол', 'Tile adhesive'),
        tr('Ламинат', 'Ламинат', 'Laminate'),
      ];

  String get unit => selected == 1 ? 'л' : (selected == 3 ? 'шт.' : 'кг');


  double _laminateWasteRate(int layout) => const [0.05, 0.07, 0.07, 0.08, 0.10, 0.12][layout.clamp(0, 5).toInt()];

  String _laminateLayoutName(int layout) {
    switch (layout) {
      case 0: return tr('Прямая', 'Рост', 'Straight');
      case 1: return tr('Смещение 1/2', 'Ҷойивазкунии 1/2', 'Half-board stagger');
      case 2: return tr('Смещение 1/3', 'Ҷойивазкунии 1/3', '1/3 stagger');
      case 3: return tr('Разбежка', 'Ҷойивазкунии гуногун', 'Random stagger');
      case 4: return tr('Диагональ 45°', 'Диагоналӣ 45°', '45° diagonal');
      default: return tr('Ёлочка*', 'Арча*', 'Herringbone*');
    }
  }

  void calculate() {
    final l = double.tryParse(lengthController.text.replaceAll(',', '.'));
    final w = double.tryParse(widthController.text.replaceAll(',', '.'));
    final h = double.tryParse(heightController.text.replaceAll(',', '.'));
    if (selected == 3) {
      final plankL = double.tryParse(plankLengthController.text.replaceAll(',', '.'));
      final plankW = double.tryParse(plankWidthController.text.replaceAll(',', '.'));
      if (l == null || w == null || plankL == null || plankW == null || l <= 0 || w <= 0 || plankL <= 0 || plankW <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Введи размеры комнаты и доски больше нуля', 'Андозаҳоро аз сифр калон ворид кунед', 'Enter positive room and plank dimensions'))));
        return;
      }
      final area = l * w;
      final boardArea = plankL * plankW;
      final wasteRate = _laminateWasteRate(laminateLayout);
      final boards = (area * (1 + wasteRate) / boardArea).ceil();
      setState(() { calculatedArea = area; result = boards.toDouble(); laminateWaste = boards * boardArea - area; });
      return;
    }
    final coats = double.tryParse(coatsController.text.replaceAll(',', '.'));
    final norm = double.tryParse(normController.text.replaceAll(',', '.'));
    if (l == null || w == null || norm == null ||
        (surface == 0 && (h == null || h <= 0)) ||
        (selected != 2 && (coats == null || coats <= 0)) ||
        l <= 0 || w <= 0 || norm <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(
            'Заполни все поля числами больше нуля',
            'Ҳама майдонҳоро бо рақами аз сифр калон пур кунед',
            'Enter numbers greater than zero in every field',
          )),
        ),
      );
      return;
    }
    final openings = surface == 0 ? double.tryParse(openingsController.text.replaceAll(',', '.')) : 0.0;
    if (surface == 0 && (openings == null || openings < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Проверь площадь окон и дверей — введи число от нуля', 'Масоҳати кушодагӣ манфӣ буда наметавонад', 'Opening area cannot be negative'))));
      return;
    }
    final grossArea = surface == 0 ? 2 * (l + w) * h! : l * w;
    final area = surface == 0 ? grossArea - openings! : grossArea;
    if (area <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Проверь размеры и площадь окон/дверей', 'Андоза ва масоҳати дару тирезаҳоро санҷед', 'Check dimensions and door/window area'))));
      return;
    }
    final passes = selected == 2 ? 1.0 : (coats ?? 1.0);
    setState(() {
      calculatedArea = area;
      result = area * passes * norm;
    });
  }

  void reset() {
    setState(() {
      lengthController.clear();
      widthController.clear();
      heightController.text = '2.7';
      coatsController.text = '2';
      openingsController.text = '0';
      normController.text = selected == 1
          ? '0.15'
          : (selected == 2 ? '4.5' : '1.2');
      result = null;
      calculatedArea = null;
      laminateWaste = null;
    });
  }

  Future<void> _saveCalculation() async {
    if (result == null || calculatedArea == null) return;
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final details = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Сохранить в объект', 'Ба объект нигоҳ доред', 'Save to project')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: tr('Название объекта', 'Номи объект', 'Project name'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: addressController,
              decoration: InputDecoration(
                labelText: tr('Адрес (необязательно)', 'Суроға (ихтиёрӣ)', 'Address (optional)'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Отмена', 'Бекор кардан', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty) return;
              Navigator.pop(dialogContext, {
                'name': nameController.text.trim(),
                'address': addressController.text.trim(),
              });
            },
            child: Text(tr('Сохранить', 'Нигоҳ доштан', 'Save')),
          ),
        ],
      ),
    );
    nameController.dispose();
    addressController.dispose();
    if (details == null) return;

    final name = details['name']!;
    final address = details['address']!;
    final index = projects.indexWhere((project) =>
        project['name'] == name && (project['address'] ?? '') == address);
    final entry = <String, dynamic>{
      'material': materials[selected],
      'surface': selected == 3 ? 'Пол' : (surface == 0 ? 'Стены' : (surface == 1 ? 'Пол' : 'Потолок')),
      'area': calculatedArea,
      'quantity': result,
      'unit': unit,
      'rate': double.tryParse(normController.text.replaceAll(',', '.')) ?? 0,
      'coats': selected == 2 || selected == 3 ? 1 : (double.tryParse(coatsController.text.replaceAll(',', '.')) ?? 1),
      if (selected == 3) 'wasteM2': laminateWaste,
      if (selected == 3) 'layout': laminateLayout,
      'date': DateTime.now().toIso8601String(),
      'purchased': false,
    };

    setState(() {
      if (index >= 0) {
        (projects[index]['items'] as List).add(entry);
      } else {
        projects.add({
          'name': name,
          'address': address,
          'created': DateTime.now().toIso8601String(),
          'items': [entry],
        });
      }
    });
    await _saveProjects();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(
        'Расчёт сохранён в объект «$name»',
        'Ҳисоб дар объекти «$name» нигоҳ дошта шуд',
        'Calculation saved to "$name"',
      ))),
    );
  }

  Future<void> _openProjects() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectsPage(
          projects: projects,
          language: language,
          onChanged: () async {
            setState(() {});
            await _saveProjects();
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text(
            'MASTER-PRO',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              tooltip: tr('Мои объекты', 'Объектҳои ман', 'My projects'),
              onPressed: _openProjects,
              icon: const Icon(Icons.folder_open_outlined),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: DropdownButton<AppLanguage>(
                value: language,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: AppLanguage.ru, child: Text('РУ')),
                  DropdownMenuItem(value: AppLanguage.tj, child: Text('ТҶ')),
                  DropdownMenuItem(value: AppLanguage.en, child: Text('EN')),
                ],
                onChanged: (v) => setState(() => language = v ?? AppLanguage.ru),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF176B57), Color(0xFF239477)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('СТРОИТЕЛЬНЫЙ КАЛЬКУЛЯТОР', 'ҲИСОБКУНАКИ СОХТМОН', 'BUILDING CALCULATOR'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Рассчитай материалы\nдля своего объекта', 'Маводи сохтмонро\nҳисоб кунед', 'Calculate materials\nfor your project'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Просто. Быстро. Без цен магазинов.', 'Осон. Зуд. Бе нархи мағозаҳо.', 'Simple. Fast. No store prices.'),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tr('Выбери материал', 'Маводро интихоб кунед', 'Choose material'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (projects.isNotEmpty)
                    TextButton.icon(
                      onPressed: _openProjects,
                      icon: const Icon(Icons.folder_outlined, size: 18),
                      label: Text('${projects.length}'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(
                  materials.length,
                  (i) => ChoiceChip(
                    label: Text(materials[i]),
                    selected: selected == i,
                    onSelected: (_) => setState(() {
                      selected = i;
                      surface = i == 2 ? 1 : 0;
                      normController.text =
                          i == 1 ? '0.15' : (i == 2 ? '4.5' : '1.2');
                      laminateWaste = null;
                      result = null;
                      calculatedArea = null;
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                tr('Размеры помещения', 'Андозаи хона', 'Room dimensions'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _field(lengthController, tr('Длина, м', 'Дарозӣ, м', 'Length, m'))),
                  const SizedBox(width: 10),
                  Expanded(child: _field(widthController, tr('Ширина, м', 'Бар, м', 'Width, m'))),
                ],
              ),
              const SizedBox(height: 10),
              if (selected != 3) ...[
                DropdownButtonFormField<int>(
                  value: surface,
                  decoration: InputDecoration(labelText: tr('Что рассчитываем', 'Чиро ҳисоб мекунем', 'Surface to calculate')),
                  items: [
                    DropdownMenuItem(value: 0, child: Text(tr('Стены', 'Деворҳо', 'Walls'))),
                    DropdownMenuItem(value: 1, child: Text(tr('Пол', 'Фарш', 'Floor'))),
                    DropdownMenuItem(value: 2, child: Text(tr('Потолок', 'Шифт', 'Ceiling'))),
                  ],
                  onChanged: (v) => setState(() { surface = v ?? surface; result = null; calculatedArea = null; }),
                ),
                const SizedBox(height: 10),
                if (surface == 0) _field(openingsController, tr('Окна и двери всего, м² (если есть)', 'Дару тиреза ҳамагӣ, м²', 'Total doors and windows, m²')),
                if (surface == 0) const SizedBox(height: 10),
                if (surface == 0) _field(heightController, tr('Высота стен, м', 'Баландии девор, м', 'Wall height, m')),
                if (surface == 0) const SizedBox(height: 10),
              ],
              if (selected == 3) ...[
                const SizedBox(height: 10),
                Text(tr('Размер одной доски, м', 'Андозаи як тахта, м', 'One plank size, m'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: [Expanded(child: _field(plankLengthController, tr('Длина доски', 'Дарозии тахта', 'Plank length'))), const SizedBox(width: 10), Expanded(child: _field(plankWidthController, tr('Ширина доски', 'Бари тахта', 'Plank width')))]),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(value: laminateLayout, decoration: InputDecoration(labelText: tr('Способ укладки', 'Тарзи гузоштан', 'Laying pattern')), items: [DropdownMenuItem(value: 0, child: Text(tr('Прямая', 'Рост', 'Straight'))), DropdownMenuItem(value: 1, child: Text(tr('Смещение 1/2', 'Ҷойивазкунии 1/2', 'Half-board stagger'))), DropdownMenuItem(value: 2, child: Text(tr('Смещение 1/3', 'Ҷойивазкунии 1/3', '1/3 stagger'))), DropdownMenuItem(value: 3, child: Text(tr('Разбежка (хаотичная)', 'Ҷойивазкунии гуногун', 'Random stagger'))), DropdownMenuItem(value: 4, child: Text(tr('Диагональ 45°', 'Диагоналӣ 45°', '45° diagonal'))), DropdownMenuItem(value: 5, child: Text(tr('Ёлочка*', 'Арча*', 'Herringbone*')))], onChanged: (v) => setState(() { laminateLayout = v ?? 0; result = null; laminateWaste = null; })),
                const SizedBox(height: 12),
                LaminateDiagram(layout: laminateLayout, title: tr('Чертёж выбранной укладки', 'Нақшаи тарзи интихобшуда', 'Selected laying diagram')),
                const SizedBox(height: 6),
                Text(tr('* Ёлочка подходит только для специального ламината с соответствующей системой замков.', '* Арча танҳо барои ламинати махсус мувофиқ аст.', '* Herringbone requires laminate designed for this pattern.'), style: const TextStyle(color: Colors.black54, fontSize: 11)),
                const SizedBox(height: 8),
                Text(tr('Отход рассчитан ориентировочно по запасу 5%, 7% или 10%. Точный раскрой зависит от размеров комнаты и расположения дверей.', 'Партов тахминан бо захираи 5%, 7% ё 10% ҳисоб мешавад.', 'Waste is estimated using 5%, 7% or 10% allowance. Exact cuts depend on room shape and door positions.'), style: const TextStyle(color: Colors.black54, fontSize: 12)),
              ] else if (selected == 2)
                _field(normController, tr('Норма на 1 м²', 'Меъёр барои 1 м²', 'Rate per m²'))
              else
                Row(
                  children: [
                    Expanded(child: _field(coatsController, tr('Слои / проходы', 'Қабатҳо', 'Coats'))),
                    const SizedBox(width: 10),
                    Expanded(child: _field(normController, tr('Норма на 1 м²', 'Меъёр барои 1 м²', 'Rate per m²'))),
                  ],
                ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'Норму можно изменить по упаковке. Для стен площадь окон и дверей вычитается; для пола и потолка считается площадь комнаты.',
                  'Меъёрро аз рӯи баста тағйир диҳед. Масоҳати дару тиреза аз девор тарҳ мешавад.',
                  'Adjust the package rate. Door/window area is deducted from walls; floor and ceiling use room area.',
                ),
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: calculate,
                  icon: const Icon(Icons.calculate_outlined),
                  label: Text(
                    tr('РАССЧИТАТЬ', 'ҲИСОБ КАРДАН', 'CALCULATE'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              if (result != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2F2EC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFB6DCCB)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('ПРИМЕРНОЕ КОЛИЧЕСТВО', 'МИҚДОРИ ТАҚРИБӢ', 'ESTIMATED AMOUNT'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF176B57),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        selected == 3 ? '${result!.toStringAsFixed(0)} $unit' : '${result!.toStringAsFixed(1)} $unit',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF145743),
                        ),
                      ),
                      if (selected == 0 || selected == 2) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${tr(selected == 0 ? 'Мешки по 20 кг:' : 'Мешки клея по 25 кг:', selected == 0 ? 'Халтаҳои 20 кг:' : 'Халтаҳои ширеши 25 кг:', selected == 0 ? '20 kg bags:' : '25 kg adhesive bags:')} ${(result! / (selected == 0 ? 20 : 25)).ceil()}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF145743)),
                        ),
                        Text('${tr('Всего купить:', 'Ҳамагӣ харидан:', 'Total to buy:')} ${((result! / (selected == 0 ? 20 : 25)).ceil() * (selected == 0 ? 20 : 25)).toStringAsFixed(0)} кг', style: const TextStyle(color: Colors.black87)),
                        Text('${tr('Остаток после работы (примерно):', 'Боқимонда баъди кор (тақрибан):', 'Approx. leftover:')} ${(((result! / (selected == 0 ? 20 : 25)).ceil() * (selected == 0 ? 20 : 25)) - result!).toStringAsFixed(1)} кг', style: const TextStyle(color: Colors.black87)),
                      ],
                      Text(
                        '${tr(selected == 3 || surface == 1 ? 'Площадь пола:' : (surface == 2 ? 'Площадь потолка:' : 'Площадь стен:'), selected == 3 || surface == 1 ? 'Масоҳати фарш:' : (surface == 2 ? 'Масоҳати шифт:' : 'Масоҳати деворҳо:'), selected == 3 || surface == 1 ? 'Floor area:' : (surface == 2 ? 'Ceiling area:' : 'Wall area:'))} ${calculatedArea!.toStringAsFixed(1)} м²',
                        style: const TextStyle(color: Colors.black87),
                      ),
                      if (selected == 3 && laminateWaste != null) ...[
                        Text('${tr('Остаток по площади:', 'Боқимонда аз рӯи масоҳат:', 'Area surplus:')} ${laminateWaste!.toStringAsFixed(2)} м²'),
                        const SizedBox(height: 8),
                        Text('${tr('Сравнение раскладок:', 'Муқоисаи тарзҳои гузоштан:', 'Laying comparison:')}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        for (final option in [0, 1, 2, 3, 4, 5])
                          Text('${_laminateLayoutName(option)}: ${((calculatedArea! * (1 + _laminateWasteRate(option)) / (double.parse(plankLengthController.text.replaceAll(',', '.')) * double.parse(plankWidthController.text.replaceAll(',', '.')))).ceil())} ${tr('досок', 'тахта', 'planks')}'),
                        Text(tr('Это оценка запаса. Нулевые отходы гарантировать нельзя: раскрой зависит от геометрии комнаты, направления укладки и повторного использования обрезков.', 'Ин захираи тахминӣ аст. Партови сифр кафолат дода намешавад.', 'This is an allowance estimate. Zero waste cannot be guaranteed; cuts depend on room geometry and reuse of offcuts.'), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        tr('Добавь небольшой запас 5–10%.', '5–10% захира илова кунед.', 'Consider adding a 5–10% allowance.'),
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _saveCalculation,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(tr('СОХРАНИТЬ В ОБЪЕКТ', 'ДАР ОБЪЕКТ НИГОҲ ДОРЕД', 'SAVE TO PROJECT')),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: reset,
                icon: const Icon(Icons.refresh),
                label: Text(tr('Очистить', 'Тоза кардан', 'Reset')),
              ),
              const SizedBox(height: 22),
              Center(
                child: Text(
                  loadingProjects ? 'MASTER-PRO • ...' : 'MASTER-PRO • v1.1',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _field(TextEditingController controller, String label) => TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {
          result = null;
          calculatedArea = null;
        }),
      );
}


class LaminateDiagram extends StatelessWidget {
  const LaminateDiagram({super.key, required this.layout, required this.title});
  final int layout;
  final String title;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFDCE6E1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 178,
              width: double.infinity,
              child: CustomPaint(painter: _LaminatePainter(layout)),
            ),
            const SizedBox(height: 4),
            Text(
              layout == 0 ? '→  Направление досок' :
              layout == 4 ? '↗  Направление укладки под 45°' :
              layout == 5 ? '⌁  V-образный рисунок' :
              '→  Смещение стыков между соседними рядами',
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      );
}

class _LaminatePainter extends CustomPainter {
  _LaminatePainter(this.layout);
  final int layout;

  @override
  void paint(Canvas canvas, Size size) {
    final room = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final border = Paint()..color = const Color(0xFF52665D)..style = PaintingStyle.stroke..strokeWidth = 2;
    final fill = Paint()..color = const Color(0xFFF5E7C9);
    canvas.drawRect(room, fill);
    canvas.save();
    canvas.clipRect(room);
    final line = Paint()..color = const Color(0xFFB18A55)..style = PaintingStyle.stroke..strokeWidth = 1;
    final plank = Paint()..color = const Color(0xFFE8D2A8)..style = PaintingStyle.fill;
    final w = room.width;
    final h = room.height;
    if (layout == 4) {
      canvas.translate(room.center.dx, room.center.dy);
      canvas.rotate(-0.785398);
      canvas.translate(-room.center.dx, -room.center.dy);
      for (double y = -h; y < h * 2; y += 19) {
        for (double x = -w; x < w * 2; x += 58) {
          final r = Rect.fromLTWH(x, y, 58, 19);
          canvas.drawRect(r, plank);
          canvas.drawRect(r, line);
        }
      }
    } else if (layout == 5) {
      final cell = 18.0;
      for (double y = room.top; y < room.bottom; y += cell * 2) {
        for (double x = room.left; x < room.right; x += cell * 2) {
          final p = Path()
            ..moveTo(x, y)
            ..lineTo(x + cell * 2, y)
            ..lineTo(x + cell * 2, y + cell)
            ..lineTo(x + cell, y + cell)
            ..lineTo(x + cell, y + cell * 2)
            ..lineTo(x, y + cell * 2)
            ..close();
          canvas.drawPath(p, plank);
          canvas.drawPath(p, line);
          canvas.drawLine(Offset(x + cell, y), Offset(x + cell, y + cell), line);
          canvas.drawLine(Offset(x, y + cell), Offset(x + cell, y + cell), line);
        }
      }
    } else {
      const rowH = 19.0;
      const boardW = 58.0;
      for (int row = 0; row < (h / rowH).ceil() + 1; row++) {
        double offset;
        if (layout == 1) {
          offset = row.isEven ? 0 : boardW / 2;
        } else if (layout == 2) {
          offset = (row % 3) * boardW / 3;
        } else if (layout == 3) {
          offset = [0.0, boardW * .35, boardW * .72, boardW * .18][row % 4];
        } else {
          offset = 0;
        }
        for (double x = room.left - boardW + offset; x < room.right; x += boardW) {
          final r = Rect.fromLTWH(x, room.top + row * rowH, boardW, rowH);
          canvas.drawRect(r, plank);
          canvas.drawRect(r, line);
        }
      }
    }
    canvas.restore();
    canvas.drawRect(room, border);
  }

  @override
  bool shouldRepaint(covariant _LaminatePainter oldDelegate) => oldDelegate.layout != layout;
}

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({
    super.key,
    required this.projects,
    required this.language,
    required this.onChanged,
  });

  final List<Map<String, dynamic>> projects;
  final AppLanguage language;
  final Future<void> Function() onChanged;

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  String tr(String ru, String tj, String en) {
    switch (widget.language) {
      case AppLanguage.ru:
        return ru;
      case AppLanguage.tj:
        return tj;
      case AppLanguage.en:
        return en;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(tr('Мои объекты', 'Объектҳои ман', 'My projects')),
        ),
        body: widget.projects.isEmpty
            ? Center(child: Text(tr('Пока нет сохранённых объектов', 'Ҳоло объектҳои нигоҳдошта нестанд', 'No saved projects yet')))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: widget.projects.length,
                itemBuilder: (context, projectIndex) {
                  final project = widget.projects[projectIndex];
                  final items = List<Map<String, dynamic>>.from(
                    (project['items'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)),
                  );
                  final bought = items.where((item) => item['purchased'] == true).length;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: ExpansionTile(
                      leading: const CircleAvatar(child: Icon(Icons.home_work_outlined)),
                      title: Text(project['name']?.toString() ?? ''),
                      subtitle: Text(
                        '${project['address'] ?? ''}\n$bought / ${items.length} ${tr('куплено', 'харида шуд', 'purchased')}',
                      ),
                      children: [
                        if (items.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(tr('Расчётов пока нет', 'Ҳоло ҳисоб нест', 'No calculations yet')),
                          ),
                        ...List.generate(items.length, (itemIndex) {
                          final item = items[itemIndex];
                          final isBought = item['purchased'] == true;
                          return CheckboxListTile(
                            value: isBought,
                            onChanged: (value) async {
                              setState(() {
                                (project['items'] as List)[itemIndex]['purchased'] = value ?? false;
                              });
                              await widget.onChanged();
                            },
                            title: Text(item['material']?.toString() ?? ''),
                            subtitle: Text(
                              '${(item['area'] as num).toStringAsFixed(1)} м² • ${(item['quantity'] as num).toStringAsFixed(1)} ${item['unit']}',
                            ),
                            secondary: IconButton(
                              tooltip: tr('Удалить', 'Нест кардан', 'Delete'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                setState(() => (project['items'] as List).removeAt(itemIndex));
                                await widget.onChanged();
                              },
                            ),
                          );
                        }),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () async {
                              setState(() => widget.projects.removeAt(projectIndex));
                              await widget.onChanged();
                            },
                            icon: const Icon(Icons.delete_forever_outlined),
                            label: Text(tr('Удалить объект', 'Объектро нест кардан', 'Delete project')),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      );
}
