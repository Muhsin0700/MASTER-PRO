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
      ];

  String get unit => selected == 1 ? 'л' : 'кг';

  void calculate() {
    final l = double.tryParse(lengthController.text.replaceAll(',', '.'));
    final w = double.tryParse(widthController.text.replaceAll(',', '.'));
    final h = double.tryParse(heightController.text.replaceAll(',', '.'));
    final coats = double.tryParse(coatsController.text.replaceAll(',', '.'));
    final norm = double.tryParse(normController.text.replaceAll(',', '.'));
    if (l == null ||
        w == null ||
        h == null ||
        coats == null ||
        norm == null ||
        l <= 0 ||
        w <= 0 ||
        h <= 0 ||
        coats <= 0 ||
        norm <= 0) {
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
    final area = 2 * (l + w) * h;
    final passes = selected == 2 ? 1.0 : coats;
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
      normController.text = selected == 1
          ? '0.15'
          : (selected == 2 ? '4.5' : '1.2');
      result = null;
      calculatedArea = null;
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
      'area': calculatedArea,
      'quantity': result,
      'unit': unit,
      'rate': double.tryParse(normController.text.replaceAll(',', '.')) ?? 0,
      'coats': selected == 2 ? 1 : (double.tryParse(coatsController.text.replaceAll(',', '.')) ?? 1),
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
                      normController.text =
                          i == 1 ? '0.15' : (i == 2 ? '4.5' : '1.2');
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
              _field(heightController, tr('Высота стен, м', 'Баландии девор, м', 'Wall height, m')),
              const SizedBox(height: 10),
              if (selected == 2)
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
                  'Норму можно изменить по инструкции на упаковке. Расчёт учитывает четыре стены, без вычета окон и дверей.',
                  'Меъёрро мувофиқи дастури баста тағйир диҳед. Ҳисоб чор деворро мегирад, тиреза ва дарҳо тарҳ карда намешаванд.',
                  'Adjust the rate to the package instructions. Calculates four walls; windows and doors are not deducted.',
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
                        '${result!.toStringAsFixed(1)} $unit',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF145743),
                        ),
                      ),
                      Text(
                        '${tr('Площадь стен:', 'Масоҳати деворҳо:', 'Wall area:')} ${calculatedArea!.toStringAsFixed(1)} м²',
                        style: const TextStyle(color: Colors.black87),
                      ),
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
