import 'package:flutter/material.dart';

void main() => runApp(const FuelCalculatorApp());

class FuelCalculatorApp extends StatelessWidget {
  const FuelCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Калькулятор палива',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const FuelCalculatorPage(),
    );
  }
}

class FuelCalculatorPage extends StatefulWidget {
  const FuelCalculatorPage({super.key});

  @override
  State<FuelCalculatorPage> createState() => _FuelCalculatorPageState();
}

class _FuelCalculatorPageState extends State<FuelCalculatorPage> {
  final _formKey = GlobalKey<FormState>();

  // Значення із прикладу
  final _h = TextEditingController(text: '1.9');
  final _c = TextEditingController(text: '21.1');
  final _s = TextEditingController(text: '2.6');
  final _n = TextEditingController(text: '0.2');
  final _o = TextEditingController(text: '7.1');
  final _w = TextEditingController(text: '53.0');
  final _a = TextEditingController(text: '14.1');

  // Результати
  String _error = '';
  bool _hasResult = false;

  double? kRS, kRG;

  Map<String, double>? dry; // склад сухої маси
  Map<String, double>? comb; // склад горючої маси

  double? qWork, qDry, qComb;

  double _parse(String v) => double.parse(v.replaceAll(',', '.'));

  String? _validatePercent(String? v) {
    if (v == null || v.trim().isEmpty) return 'Введіть значення';
    final s = v.replaceAll(',', '.').trim();
    final value = double.tryParse(s);
    if (value == null) return 'Некоректне число';
    if (value < 0 || value > 100) return 'Має бути 0..100';
    return null;
    }

  double _lhv({required double H, required double C, required double S, required double O, required double W}) {
    // Q = 0.339*C + 1.03*H + 0.109*S - 0.108*O - 0.025*W   (МДж/кг), компоненти у %
    return 0.339 * C + 1.03 * H + 0.109 * S - 0.108 * O - 0.025 * W;
  }

  void _calculate() {
    setState(() {
      _error = '';
      _hasResult = false;
    });

    if (!_formKey.currentState!.validate()) return;

    final Hp = _parse(_h.text);
    final Cp = _parse(_c.text);
    final Sp = _parse(_s.text);
    final Np = _parse(_n.text);
    final Op = _parse(_o.text);
    final Wp = _parse(_w.text);
    final Ap = _parse(_a.text);

    final sum = Hp + Cp + Sp + Np + Op + Wp + Ap;

    // Перевірка суми
    String sumWarn = '';
    if ((sum - 100).abs() > 1e-6) {
      sumWarn = 'Увага: сума компонентів = ${sum.toStringAsFixed(4)}% (бажано 100%).';
    }

    // Перевірка знаменників
    if ((100 - Wp) <= 0) {
      setState(() {
        _error = 'Помилка: (100 - Wp) ≤ 0. Перевірте Wp.';
      });
      return;
    }
    if ((100 - Wp - Ap) <= 0) {
      setState(() {
        _error = 'Помилка: (100 - Wp - Ap) ≤ 0. Перевірте Wp та Ap.';
      });
      return;
    }

    final Krs = 100 / (100 - Wp);
    final Krg = 100 / (100 - Wp - Ap);

    final dryMap = <String, double>{
      'Hс': Hp * Krs,
      'Cс': Cp * Krs,
      'Sс': Sp * Krs,
      'Nс': Np * Krs,
      'Oс': Op * Krs,
      'Aс': Ap * Krs,
    };

    final combMap = <String, double>{
      'Hг': Hp * Krg,
      'Cг': Cp * Krg,
      'Sг': Sp * Krg,
      'Nг': Np * Krg,
      'Oг': Op * Krg,
    };

    final Qwork = _lhv(H: Hp, C: Cp, S: Sp, O: Op, W: Wp);
    final Qdry = _lhv(
      H: dryMap['Hс']!,
      C: dryMap['Cс']!,
      S: dryMap['Sс']!,
      O: dryMap['Oс']!,
      W: 0,
    );
    final Qcomb = _lhv(
      H: combMap['Hг']!,
      C: combMap['Cг']!,
      S: combMap['Sг']!,
      O: combMap['Oг']!,
      W: 0,
    );

    setState(() {
      kRS = Krs;
      kRG = Krg;
      dry = dryMap;
      comb = combMap;
      qWork = Qwork;
      qDry = Qdry;
      qComb = Qcomb;
      _hasResult = true;
      _error = sumWarn;
    });
  }

  void _fillVarValue() {
    // Значення для варіанту 7
    setState(() {
      _h.text = '1.4';
      _c.text = '71.7';
      _s.text = '1.8';
      _n.text = '0.8';
      _o.text = '1.4';
      _w.text = '6.0';
      _a.text = '16.9';
      _hasResult = false;
      _error = '';
    });
  }

  Widget _field(String label, TextEditingController c) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: false),
      decoration: InputDecoration(
        labelText: label,
        suffixText: '%',
        border: const OutlineInputBorder(),
      ),
      validator: _validatePercent,
    );
  }

  Widget _resultTile(String title, String value) {
    return ListTile(
      title: Text(title),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      dense: true,
    );
  }

  @override
  void dispose() {
    _h.dispose();
    _c.dispose();
    _s.dispose();
    _n.dispose();
    _o.dispose();
    _w.dispose();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).size.width >= 700 ? 24.0 : 16.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Калькулятор складу палива та НТЗ'),
        actions: [
          IconButton(
            onPressed: _fillVarValue,
            tooltip: 'Підставити значення із завдання',
            icon: const Icon(Icons.auto_fix_high),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.all(pad),
            children: [
              const Text(
                'Введіть склад робочої маси (у %): HP, CP, SP, NP, OP, WP, AP.',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),

              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.8,
                ),
                children: [
                  _field('HP (водень)', _h),
                  _field('CP (вуглець)', _c),
                  _field('SP (сірка)', _s),
                  _field('NP (азот)', _n),
                  _field('OP (кисень)', _o),
                  _field('WP (волога)', _w),
                  _field('AP (зола)', _a),
                ],
              ),

              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate),
                label: const Text('Розрахувати'),
              ),

              if (_error.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _error,
                  style: TextStyle(
                    color: _error.startsWith('Помилка') ? Colors.red : Colors.orange[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              if (_hasResult) ...[
                Card(
                  child: Column(
                    children: [
                      _resultTile('KРС = 100 / (100 - WР)', kRS!.toStringAsFixed(4)),
                      _resultTile('KРГ = 100 / (100 - WР - AР)', kRG!.toStringAsFixed(4)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Card(
                  child: Column(
                    children: [
                      const ListTile(
                        title: Text('Склад сухої маси (%, Hс Cс Sс Nс Oс Aс)'),
                      ),
                      ...dry!.entries.map((e) => _resultTile(e.key, e.value.toStringAsFixed(4))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Card(
                  child: Column(
                    children: [
                      const ListTile(
                        title: Text('Склад горючої маси (%, Hг Cг Sг Nг Oг)'),
                      ),
                      ...comb!.entries.map((e) => _resultTile(e.key, e.value.toStringAsFixed(4))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Card(
                  child: Column(
                    children: [
                      const ListTile(
                        title: Text('Нижча теплота згоряння (МДж/кг)'),
                        subtitle: Text('Q = 0.339·C + 1.03·H + 0.109·S − 0.108·O − 0.025·W'),
                      ),
                      _resultTile('Q для робочої маси', qWork!.toStringAsFixed(4)),
                      _resultTile('Q для сухої маси', qDry!.toStringAsFixed(4)),
                      _resultTile('Q для горючої маси', qComb!.toStringAsFixed(4)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}