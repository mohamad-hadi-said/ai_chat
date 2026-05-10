import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api_client.dart';
import '../../core/logger/async_logger.dart';

class ConfigState extends ChangeNotifier {
  String _endpoint = '';
  String _apiKey = '';
  bool _isLoading = false;
  String? _errorMessage;
  List<String> _availableModels = [];
  String? _selectedModel;

  String get endpoint => _endpoint;
  String get apiKey => _apiKey;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<String> get availableModels => _availableModels;
  String? get selectedModel => _selectedModel;

  bool get isConfigured => _endpoint.isNotEmpty && _selectedModel != null;

  Future<void> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    _endpoint = prefs.getString('endpoint') ?? '';
    _apiKey = prefs.getString('apiKey') ?? '';
    notifyListeners();
  }

  Future<void> updateConfig(String endpoint, String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('endpoint', endpoint);
    await prefs.setString('apiKey', apiKey);
    _endpoint = endpoint;
    _apiKey = apiKey;
    _errorMessage = null;
    notifyListeners();
  }

  void setSelectedModel(String? model) {
    _selectedModel = model;
    notifyListeners();
  }

  Future<bool> testConnection() async {
    if (_endpoint.isEmpty) {
      _errorMessage = 'Endpoint cannot be empty';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final client = ApiClient(baseUrl: _endpoint, apiKey: _apiKey);
    try {
      await client.get('/health');
      AsyncLogger.instance.log('Health check successful for $_endpoint');
      
      await fetchModels();
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Connection failed: $e';
      AsyncLogger.instance.log('Connection test failed: $e', level: LogLevel.error);
      _isLoading = false;
      notifyListeners();
      return false;
    } finally {
      client.dispose();
    }
  }

  Future<void> fetchModels() async {
    final client = ApiClient(baseUrl: _endpoint, apiKey: _apiKey);
    try {
      final response = await client.get('/v1/models');
      if (response is Map && response['data'] is List) {
        _availableModels = (response['data'] as List)
            .map((m) => m['id']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toList();
      } else {
        _availableModels = [];
      }
      
      if (_availableModels.isNotEmpty && _selectedModel == null) {
        _selectedModel = _availableModels.first;
      }
      notifyListeners();
    } catch (e) {
      AsyncLogger.instance.log('Failed to fetch models: $e', level: LogLevel.error);
      rethrow;
    } finally {
      client.dispose();
    }
  }
}
