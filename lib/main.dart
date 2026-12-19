import 'package:flutter/material.dart';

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
        filled: true, fillColor: Colors.white,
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

  @override
  void dispose() {
    lengthController.dispose(); widthController.dispose(); heightController.dispose();
    coatsController.dispose(); normController.dispose(); super.dispose();
  }

  String tr(String ru, String tj, String en) {
    switch (language) {
      case AppLanguage.ru: return ru;
      case AppLanguage.tj: return tj;
      case AppLanguage.en: return en;
    }
  }

  List<String> get materials => [
    tr('Шпаклёвка', 'Шпаклёвка', 'Wall putty'),
    tr('Краска', 'Ранг', 'Paint'),
    tr('Плиточный клей', 'Ширеши сафол', 'Tile adhesive'),
    tr('Штукатурка', 'Андова', 'Plaster'),
  ];
  String get unit => selected == 1 ? 'л' : 'кг';

  void calculate() {
    final l = double.tryParse(lengthController.text.replaceAll(',', '.'));
    final w = double.tryParse(widthController.text.replaceAll(',', '.'));
    final h = double.tryParse(heightController.text.replaceAll(',', '.'));
    final coats = double.tryParse(coatsController.text.replaceAll(',', '.'));
    final norm = double.tryParse(normController.text.replaceAll(',', '.'));
    if (l == null || w == null || h == null || coats == null || norm == null ||
        l <= 0 || w <= 0 || h <= 0 || coats <= 0 || norm <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(
        'Заполни все поля числами больше нуля',
        'Ҳама майдонҳоро бо рақами аз сифр калон пур кунед',
        'Enter numbers greater than zero in every field'))));
      return;
    }
    final area = 2 * (l + w) * h;
    setState(() => result = area * coats * norm);
  }

  void reset() {
    setState(() {
      lengthController.clear(); widthController.clear();
      heightController.text = '2.7'; coatsController.text = '2';
      normController.text = selected == 1 ? '0.15' : (selected == 2 ? '4.5' : '1.2');
      result = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('MASTER-PRO', style: TextStyle(fontWeight: FontWeight.w800)),
      actions: [Padding(
        padding: const EdgeInsets.only(right: 12),
        child: DropdownButton<AppLanguage>(
          value: language, underline: const SizedBox(),
          items: const [
            DropdownMenuItem(value: AppLanguage.ru, child: Text('РУ')),
            DropdownMenuItem(value: AppLanguage.tj, child: Text('ТҶ')),
            DropdownMenuItem(value: AppLanguage.en, child: Text('EN')),
          ],
          onChanged: (v) => setState(() => language = v ?? AppLanguage.ru),
        ),
      )],
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(colors: [Color(0xFF176B57), Color(0xFF239477)]),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('СТРОИТЕЛЬНЫЙ КАЛЬКУЛЯТОР', 'ҲИСОБКУНАКИ СОХТМОН', 'BUILDING CALCULATOR'),
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(tr('Рассчитай материалы\nдля своего объекта', 'Маводи сохтмонро\nҳисоб кунед', 'Calculate materials\nfor your project'),
            style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(tr('Просто. Быстро. Без цен магазинов.', 'Осон. Зуд. Бе нархи мағозаҳо.', 'Simple. Fast. No store prices.'),
            style: const TextStyle(color: Colors.white70)),
        ]),
      ),
      const SizedBox(height: 22),
      Text(tr('Выбери материал', 'Маводро интихоб кунед', 'Choose material'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: List.generate(materials.length, (i) =>
        ChoiceChip(label: Text(materials[i]), selected: selected == i, onSelected: (_) => setState(() {
          selected = i;
          normController.text = i == 1 ? '0.15' : (i == 2 ? '4.5' : '1.2');
          result = null;
        })),
      )),
      const SizedBox(height: 20),
      Text(tr('Размеры помещения', 'Андозаи хона', 'Room dimensions'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _field(lengthController, tr('Длина, м', 'Дарозӣ, м', 'Length, m'))),
        const SizedBox(width: 10),
        Expanded(child: _field(widthController, tr('Ширина, м', 'Бар, м', 'Width, m'))),
      ]),
      const SizedBox(height: 10),
      _field(heightController, tr('Высота стен, м', 'Баландии девор, м', 'Wall height, m')),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _field(coatsController, tr('Слои / проходы', 'Қабатҳо', 'Coats'))),
        const SizedBox(width: 10),
        Expanded(child: _field(normController, tr('Норма на 1 м²', 'Меъёр барои 1 м²', 'Rate per m²'))),
      ]),
      const SizedBox(height: 8),
      Text(tr(
        'Норму можно изменить по инструкции на упаковке. Расчёт учитывает четыре стены, без вычета окон и дверей.',
        'Меъёрро мувофиқи дастури баста тағйир диҳед. Ҳисоб чор деворро мегирад, тиреза ва дарҳо тарҳ карда намешаванд.',
        'Adjust the rate to the package instructions. Calculates four walls; windows and doors are not deducted.'),
        style: const TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 18),
      SizedBox(height: 54, child: FilledButton.icon(
        onPressed: calculate, icon: const Icon(Icons.calculate_outlined),
        label: Text(tr('РАССЧИТАТЬ', 'ҲИСОБ КАРДАН', 'CALCULATE'),
          style: const TextStyle(fontWeight: FontWeight.bold)),
      )),
      if (result != null) ...[
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFFE2F2EC),
            borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFB6DCCB))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('ПРИМЕРНОЕ КОЛИЧЕСТВО', 'МИҚДОРИ ТАҚРИБӢ', 'ESTIMATED AMOUNT'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF176B57))),
            const SizedBox(height: 6),
            Text(result!.toStringAsFixed(1) + ' ' + unit,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Color(0xFF145743))),
            Text(tr('Добавь небольшой запас 5–10%.', '5–10% захира илова кунед.', 'Consider adding a 5–10% allowance.'),
              style: const TextStyle(color: Colors.black54)),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: reset, icon: const Icon(Icons.refresh),
        label: Text(tr('Очистить', 'Тоза кардан', 'Reset'))),
      const SizedBox(height: 22),
      Center(child: Text('MASTER-PRO • v1.0', style: TextStyle(color: Colors.grey.shade500, fontSize: 12))),
    ])),
  );

  Widget _field(TextEditingController controller, String label) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => setState(() => result = null),
  );
}
