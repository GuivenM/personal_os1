import '../api/api_client.dart';
import '../models/quit_model.dart';

/// Matches `Controllers\AddictionController`:
/// - `GET    /addictions`                → all trackers with stats
/// - `POST   /addictions`                → create
/// - `GET    /addictions/{id}`           → one tracker + last 30 logs
/// - `PUT    /addictions/{id}`           → rename / daily cost / archive
/// - `DELETE /addictions/{id}`           → delete for good (sensitive data)
/// - `POST   /addictions/{id}/relapse`   → log a relapse, restarts the run
/// - `POST   /addictions/{id}/craving`   → log a craving
class QuitApi {
  QuitApi(this._client);

  final ApiClient _client;

  Future<List<QuitTracker>> list() async {
    final json = await _client.get('/addictions');
    return (json as List<dynamic>? ?? const []).map((e) => QuitTracker.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<QuitTracker> get(int id) async {
    final json = await _client.get('/addictions/$id');
    return QuitTracker.fromJson(json as Map<String, dynamic>);
  }

  /// [quitAt] is a `YYYY-MM-DD` date; omit it to start counting right now.
  Future<QuitTracker> create({required String name, double? dailyCost, String? quitAt}) async {
    final json = await _client.post('/addictions', body: {
      'name': name,
      if (dailyCost != null) 'daily_cost': dailyCost,
      if (quitAt != null) 'quit_at': quitAt,
    });
    return QuitTracker.fromJson(json as Map<String, dynamic>);
  }

  Future<QuitTracker> update(int id, {String? name, bool? active}) async {
    final json = await _client.put('/addictions/$id', body: {
      if (name != null) 'name': name,
      if (active != null) 'active': active,
    });
    return QuitTracker.fromJson(json as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await _client.delete('/addictions/$id');
  }

  Future<QuitTracker> relapse(int id, {String? trigger, String? note}) async {
    final json = await _client.post('/addictions/$id/relapse', body: {
      if (trigger != null && trigger.isNotEmpty) 'trigger': trigger,
      if (note != null && note.isNotEmpty) 'note': note,
    });
    return QuitTracker.fromJson(json as Map<String, dynamic>);
  }

  Future<QuitTracker> craving(int id, {int? intensity, String? trigger, String? note}) async {
    final json = await _client.post('/addictions/$id/craving', body: {
      if (intensity != null) 'intensity': intensity,
      'resisted': true,
      if (trigger != null && trigger.isNotEmpty) 'trigger': trigger,
      if (note != null && note.isNotEmpty) 'note': note,
    });
    return QuitTracker.fromJson(json as Map<String, dynamic>);
  }
}
