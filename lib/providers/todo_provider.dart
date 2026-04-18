// lib/providers/todo_provider.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../data/models/todo_model.dart';
import '../data/services/todo_repository.dart';

enum TodoStatus { initial, loading, success, error }

enum TodoFilter { all, done, pending }

class TodoProvider extends ChangeNotifier {
  TodoProvider({TodoRepository? repository})
      : _repository = repository ?? TodoRepository();

  final TodoRepository _repository;

  // ── Raw state (semua todo dari server) ─────────
  List<TodoModel> _allTodos = [];

  // ── UI state ────────────────────────────────────
  TodoStatus _status = TodoStatus.initial;
  TodoModel? _selectedTodo;
  String _errorMessage = '';
  String _searchQuery = '';
  TodoFilter _filter = TodoFilter.all;

  // ── Pagination (client-side) ─────────────────────
  static const int _perPage = 10;
  int _visibleCount = _perPage;

  // ── Getters ──────────────────────────────────────
  TodoStatus get status => _status;
  TodoModel? get selectedTodo => _selectedTodo;
  String get errorMessage => _errorMessage;
  TodoFilter get filter => _filter;

  /// List todo yang sudah difilter + search (client-side)
  List<TodoModel> get _filteredTodos {
    var list = _allTodos;

    // Filter berdasarkan status isDone
    switch (_filter) {
      case TodoFilter.done:
        list = list.where((t) => t.isDone).toList();
        break;
      case TodoFilter.pending:
        list = list.where((t) => !t.isDone).toList();
        break;
      case TodoFilter.all:
        break;
    }

    // Filter berdasarkan search query
    if (_searchQuery.isNotEmpty) {
      list = list
          .where((t) =>
      t.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          t.description
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()))
          .toList();
    }

    return list;
  }

  /// Todos yang ditampilkan (sudah dipaginasi client-side)
  List<TodoModel> get todos {
    final filtered = _filteredTodos;
    if (_visibleCount >= filtered.length) return List.unmodifiable(filtered);
    return List.unmodifiable(filtered.take(_visibleCount).toList());
  }

  bool get hasMore => _visibleCount < _filteredTodos.length;

  // ── Stats (selalu dari semua data, tidak terpengaruh filter) ──
  int get totalTodos => _allTodos.length;
  int get doneTodos => _allTodos.where((t) => t.isDone).length;
  int get pendingTodos => _allTodos.where((t) => !t.isDone).length;

  // ── Load All Todos (dari server) ──────────────────
  Future<void> loadTodos({required String authToken}) async {
    _status = TodoStatus.loading;
    _visibleCount = _perPage;
    notifyListeners();

    final result = await _repository.getTodos(authToken: authToken);

    if (result.success && result.data != null) {
      _allTodos = result.data!;
      _status = TodoStatus.success;
    } else {
      _errorMessage = result.message;
      _status = TodoStatus.error;
    }
    notifyListeners();
  }

  // ── Load More (client-side pagination) ────────────
  void loadMore() {
    if (!hasMore) return;
    _visibleCount += _perPage;
    notifyListeners();
  }

  // ── Load Single Todo ───────────────────────────────
  Future<void> loadTodoById({
    required String authToken,
    required String todoId,
  }) async {
    _status = TodoStatus.loading;
    notifyListeners();

    final result = await _repository.getTodoById(
        authToken: authToken, todoId: todoId);

    if (result.success && result.data != null) {
      _selectedTodo = result.data;
      _status = TodoStatus.success;
    } else {
      _errorMessage = result.message;
      _status = TodoStatus.error;
    }
    notifyListeners();
  }

  // ── Create Todo ────────────────────────────────────
  Future<bool> addTodo({
    required String authToken,
    required String title,
    required String description,
  }) async {
    _status = TodoStatus.loading;
    notifyListeners();

    final result = await _repository.createTodo(
      authToken: authToken,
      title: title,
      description: description,
    );

    if (result.success) {
      final listResult = await _repository.getTodos(authToken: authToken);
      if (listResult.success && listResult.data != null) {
        _allTodos = listResult.data!;
        _visibleCount = _perPage;
      }
      _status = TodoStatus.success;
      notifyListeners();
      return true;
    }

    _errorMessage = result.message;
    _status = TodoStatus.error;
    notifyListeners();
    return false;
  }

  // ── Update Todo (Toggle isDone / Edit) ─────────────
  Future<bool> editTodo({
    required String authToken,
    required String todoId,
    required String title,
    required String description,
    required bool isDone,
  }) async {
    // 1. Optimistic update: update lokal dulu agar filter langsung bereaksi
    final idx = _allTodos.indexWhere((t) => t.id == todoId);
    TodoModel? oldTodo;
    if (idx != -1) {
      oldTodo = _allTodos[idx];
      _allTodos[idx] = TodoModel(
        id: oldTodo.id,
        userId: oldTodo.userId,
        title: title,
        description: description,
        isDone: isDone,
        cover: oldTodo.cover,
        createdAt: oldTodo.createdAt,
        updatedAt: oldTodo.updatedAt,
      );
      notifyListeners(); // filter langsung update tanpa loading screen
    }

    // 2. Hit API
    final result = await _repository.updateTodo(
      authToken: authToken,
      todoId: todoId,
      title: title,
      description: description,
      isDone: isDone,
    );

    if (result.success) {
      // 3. Sinkronisasi dengan server (silent, tanpa loading state)
      final listResult = await _repository.getTodos(authToken: authToken);
      if (listResult.success && listResult.data != null) {
        _allTodos = listResult.data!;
      }

      // Update selectedTodo jika sedang dibuka
      if (_selectedTodo?.id == todoId) {
        final detailResult = await _repository.getTodoById(
            authToken: authToken, todoId: todoId);
        if (detailResult.success && detailResult.data != null) {
          _selectedTodo = detailResult.data;
        }
      }

      _status = TodoStatus.success;
      notifyListeners();
      return true;
    }

    // 4. Rollback jika API gagal
    if (oldTodo != null && idx != -1) {
      _allTodos[idx] = oldTodo;
    }
    _errorMessage = result.message;
    _status = TodoStatus.error;
    notifyListeners();
    return false;
  }

  // ── Update Cover ───────────────────────────────────
  Future<bool> updateCover({
    required String authToken,
    required String todoId,
    File? imageFile,
    Uint8List? imageBytes,
    String imageFilename = 'cover.jpg',
  }) async {
    _status = TodoStatus.loading;
    notifyListeners();

    final result = await _repository.updateTodoCover(
      authToken: authToken,
      todoId: todoId,
      imageFile: imageFile,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );

    if (result.success) {
      final detailResult = await _repository.getTodoById(
          authToken: authToken, todoId: todoId);
      if (detailResult.success && detailResult.data != null) {
        _selectedTodo = detailResult.data;
        final idx = _allTodos.indexWhere((t) => t.id == todoId);
        if (idx != -1) _allTodos[idx] = detailResult.data!;
      }
      _status = TodoStatus.success;
      notifyListeners();
      return true;
    }

    _errorMessage = result.message;
    _status = TodoStatus.error;
    notifyListeners();
    return false;
  }

  // ── Delete Todo ────────────────────────────────────
  Future<bool> removeTodo({
    required String authToken,
    required String todoId,
  }) async {
    _status = TodoStatus.loading;
    notifyListeners();

    final result = await _repository.deleteTodo(
        authToken: authToken, todoId: todoId);

    if (result.success) {
      _allTodos.removeWhere((t) => t.id == todoId);
      _selectedTodo = null;
      _status = TodoStatus.success;
      notifyListeners();
      return true;
    }

    _errorMessage = result.message;
    _status = TodoStatus.error;
    notifyListeners();
    return false;
  }

  // ── Filter (client-side) ─────────────────────────
  void setFilter(TodoFilter newFilter) {
    if (_filter == newFilter) return;
    _filter = newFilter;
    _visibleCount = _perPage;
    notifyListeners();
  }

  // ── Search (client-side) ─────────────────────────
  void updateSearchQuery(String query) {
    _searchQuery = query;
    _visibleCount = _perPage;
    notifyListeners();
  }

  void clearSelectedTodo() {
    _selectedTodo = null;
    notifyListeners();
  }
}