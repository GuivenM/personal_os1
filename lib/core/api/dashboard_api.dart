import '../api/api_client.dart';
import '../models/dashboard_model.dart';

class DashboardApi {
  DashboardApi(this._client);

  final ApiClient _client;

  Future<DashboardResponse> getDashboard() async {
    return DashboardResponse.fromJson(await getDashboardRaw());
  }

  /// Raw JSON, kept as is for the offline cache.
  Future<Map<String, dynamic>> getDashboardRaw() async {
    final json = await _client.get('/dashboard');
    return Map<String, dynamic>.from(json as Map);
  }
}
