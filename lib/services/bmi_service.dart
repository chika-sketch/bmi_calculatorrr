import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/bmi_category.dart';

class BmiService {
  static const _endpoint = 'https://example.com/bmi_categories.json';

  /// Mengambil daftar kategori BMI dari server
  static Future<List<BmiCategory>> fetchCategories() async {
    final response = await http
      .get(Uri.parse(_endpoint))
      .timeout(const Duration(seconds: 5));

    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data
          .map((item) => BmiCategory.fromJson(item as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception(
        'Gagal memuat data (HTTP ${response.statusCode})'
      );
    }
  }
}
