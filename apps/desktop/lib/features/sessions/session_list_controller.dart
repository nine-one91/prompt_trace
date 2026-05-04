import 'package:flutter/foundation.dart';
import 'package:prompt_trace_core/core.dart';

final class SessionListController extends ChangeNotifier {
  SessionListController({required SessionRepository repository})
    : _repository = repository;

  final SessionRepository _repository;

  var _records = const <SessionRecord>[];
  var _isLoading = false;
  String? _errorMessage;
  String? _selectedSessionId;

  List<SessionRecord> get records => _records;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  String? get selectedSessionId => _selectedSessionId;

  bool get isEmpty => !_isLoading && _errorMessage == null && _records.isEmpty;

  Future<void> load({int limit = 100}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _records = await _repository.listSessions(limit: limit);
    } catch (error) {
      _records = const <SessionRecord>[];
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectSession(String sessionId) {
    _selectedSessionId = sessionId;
    notifyListeners();
  }
}
