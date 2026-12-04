import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/client_model.dart';
import 'api_service.dart';

class ClientService {
  final ApiService apiService;

  ClientService(this.apiService);

  Future<List<ClientModel>> fetchClients({String? search}) async {
    final uri = Uri.parse('${apiService.baseUrl}/api/clients').replace(
      queryParameters: (search != null && search.trim().isNotEmpty)
          ? {'search': search.trim()}
          : null,
    );
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => ClientModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to load clients (${response.statusCode})');
  }

  Future<RepositoryValidationModel> validateRepository(String path) async {
    final response = await http.post(
      Uri.parse('${apiService.baseUrl}/api/clients/validate-repository'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'path': path}),
    );
    if (response.statusCode == 200) {
      return RepositoryValidationModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw Exception('Failed to validate repository (${response.statusCode})');
  }

  Future<RepositoryValidationModel> cloneRepository({
    required String gitUrl,
    required String targetPath,
  }) async {
    final response = await http.post(
      Uri.parse('${apiService.baseUrl}/api/clients/clone-repository'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'git_url': gitUrl, 'target_path': targetPath}),
    );
    if (response.statusCode == 200) {
      return RepositoryValidationModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    final detail = _extractDetail(response.body);
    throw Exception(detail ?? 'Failed to clone repository (${response.statusCode})');
  }

  Future<ClientModel> createClient({
    required String clientName,
    required String homeRepositoryPath,
    bool allowUnverified = false,
  }) async {
    final response = await http.post(
      Uri.parse('${apiService.baseUrl}/api/clients'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'client_name': clientName,
        'home_repository_path': homeRepositoryPath,
        'allow_unverified': allowUnverified,
      }),
    );
    if (response.statusCode == 201) {
      return ClientModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    final detail = _extractDetail(response.body);
    throw Exception(detail ?? 'Failed to create client (${response.statusCode})');
  }

  Future<ClientModel> updateClient({
    required int clientId,
    String? clientName,
    String? homeRepositoryPath,
    bool allowUnverified = false,
  }) async {
    final response = await http.put(
      Uri.parse('${apiService.baseUrl}/api/clients/$clientId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'client_name': ?clientName,
        'home_repository_path': ?homeRepositoryPath,
        'allow_unverified': allowUnverified,
      }),
    );
    if (response.statusCode == 200) {
      return ClientModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    final detail = _extractDetail(response.body);
    throw Exception(detail ?? 'Failed to update client (${response.statusCode})');
  }

  Future<void> deleteClient(int clientId) async {
    final response = await http.delete(
      Uri.parse('${apiService.baseUrl}/api/clients/$clientId'),
    );
    if (response.statusCode != 204) {
      final detail = _extractDetail(response.body);
      throw Exception(detail ?? 'Failed to delete client (${response.statusCode})');
    }
  }

  String? _extractDetail(String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      return decoded['detail'] as String?;
    } catch (_) {
      return null;
    }
  }
}
