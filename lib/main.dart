import 'package:flutter/material.dart';
import 'models/bmi_category.dart';
import 'services/bmi_service.dart';
import 'services/storage_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BMI Calculator',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.green,
      ),
      home: const BmiHome(),
    );
  }
}

class BmiHome extends StatefulWidget {
  const BmiHome({super.key});

  @override
  State<BmiHome> createState() => _BmiHomeState();
}

class _BmiHomeState extends State<BmiHome> {
  late Future<List<BmiCategory>> _futureCats;
  double _height = 170, _weight = 60;
  bool _isMale = true;

  @override
  void initState() {
    super.initState();

    StorageService.loadInputs().then((m) {
      if (!mounted) return;
      setState(() {
        _height = m['height'] ?? _height;
        _weight = m['weight'] ?? _weight;
      });
    });

    _futureCats = StorageService.loadCachedCategories().then((cache) {
      if (cache != null) return cache;
      return BmiService.fetchCategories().then((fresh) {
        StorageService.cacheCategories(fresh);
        return fresh;
      });
    });
  }

  void showResult(BuildContext ctx) {
    final bmi = _weight / ((_height / 100) * (_height / 100));
    StorageService.saveInputs(_height, _weight);

    Navigator.push(
      ctx,
      MaterialPageRoute(
        builder: (_) => BmiResult(
          isMale: _isMale,
          bmi: bmi,
          futureCats: _futureCats,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BMI Calculator'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ToggleButtons(
              children: const [
                Icon(Icons.male),
                Icon(Icons.female),
              ],
              isSelected: [_isMale, !_isMale],
              onPressed: (index) {
                setState(() {
                  _isMale = index == 0;
                });
              },
            ),
            const SizedBox(height: 16.0),
            Text('Height (cm): ${_height.toStringAsFixed(1)}'),
            Slider(
              value: _height,
              min: 100.0,
              max: 250.0,
              onChanged: (value) {
                setState(() => _height = value);
              },
            ),
            const SizedBox(height: 16.0),
            Text('Weight (kg): ${_weight.toStringAsFixed(1)}'),
            Slider(
              value: _weight,
              min: 30.0,
              max: 150.0,
              onChanged: (value) {
                setState(() => _weight = value);
              },
            ),
            const SizedBox(height: 16.0),
            ElevatedButton(
              onPressed: () => showResult(context),
              child: const Text('Calculate BMI'),
            ),
          ],
        ),
      ),
    );
  }
}

class BmiResult extends StatelessWidget {
  final bool isMale;
  final double bmi;
  final Future<List<BmiCategory>> futureCats;

  const BmiResult({
    super.key,
    required this.isMale,
    required this.bmi,
    required this.futureCats,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BMI Result'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Clear Cache',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await StorageService.clearCache();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cache cleared!')),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<BmiCategory>>(
        future: futureCats,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final fallbackCats = <BmiCategory>[
            BmiCategory(
              min: 0,
              max: 18.5,
              label: 'Underweight',
              advice: 'Perlu meningkatkan asupan nutrisi dan menjaga berat badan ideal.',
            ),
            BmiCategory(
              min: 18.5,
              max: 25.0,
              label: 'Ideal',
              advice: 'Berat badan kamu sudah ideal. Pertahankan pola hidup sehat.',
            ),
            BmiCategory(
              min: 25.0,
              max: 30.0,
              label: 'Overweight',
              advice: 'Mulai perhatikan pola makan dan aktivitas fisik.',
            ),
            BmiCategory(
              min: 30.0,
              max: 1000.0,
              label: 'Obesitas',
              advice: 'Disarankan konsultasi dan menjaga pola hidup sehat.',
            ),
          ];

          final cats = snap.data ?? fallbackCats;

          final cat = cats.firstWhere(
            (c) => bmi >= c.min && bmi < c.max,
            orElse: () => fallbackCats.last,
          );

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Gender: ${isMale ? 'Male' : 'Female'}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your BMI: ${bmi.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Category: ${cat.label}',
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Advice: ${cat.advice}',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}