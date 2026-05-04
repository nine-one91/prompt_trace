import 'package:flutter/foundation.dart';
import 'package:prompt_trace_core/core.dart';

enum SessionDetailTab { prompt, result, review, suggestions }

final class SessionDetailController extends ChangeNotifier {
  SessionDetailController({required SessionRepository repository})
    : _repository = repository;

  final SessionRepository _repository;

  SessionRecord? _record;
  var _isLoading = false;
  String? _errorMessage;
  var _selectedTab = SessionDetailTab.prompt;

  SessionRecord? get record => _record;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  SessionDetailTab get selectedTab => _selectedTab;

  String get prompt => _record?.session.prompt ?? '';

  SessionResult? get result => _record?.result;

  Review? get review => _record?.review;

  Map<String, Object?> get metadata {
    return _record?.session.metadata ?? const <String, Object?>{};
  }

  List<String> get promptSuggestions {
    return _record?.review?.promptSuggestions ?? const <String>[];
  }

  String get gitDiff => _record?.result?.gitDiff ?? '';

  Reliability? get reliability => _record?.result?.reliability;

  bool get isLowReliability => reliability == Reliability.low;

  String? get reviewErrorMessage => _record?.review?.errorMessage;

  Future<void> load(String sessionId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _record = await _repository.findSessionById(sessionId);
    } catch (error) {
      _record = null;
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectTab(SessionDetailTab tab) {
    _selectedTab = tab;
    notifyListeners();
  }
}
