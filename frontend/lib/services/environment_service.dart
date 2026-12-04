import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class EnvironmentService {
  final ApiService apiService;

  EnvironmentService(this.apiService);

  Future<Map<String, dynamic>> getEnvironmentStatus() async {
    final response = await http.get(
      Uri.parse('${apiService.baseUrl}/api/environment/status'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to load environment status (${response.statusCode})');
  }

  Future<Map<String, dynamic>> validateEnvironment() async {
    final response = await http.post(
      Uri.parse('${apiService.baseUrl}/api/environment/validate'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to validate environment (${response.statusCode})');
  }
}
