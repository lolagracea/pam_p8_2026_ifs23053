// lib/data/models/todo_model.dart

import '../../core/constants/api_constants.dart';

class TodoModel {
  const TodoModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.isDone,
    this.cover,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final bool isDone;
  final String? cover;
  final String createdAt;
  final String updatedAt;

  String? get urlCover => cover != null
      ? '${ApiConstants.baseUrl}${ApiConstants.todosCover(id)}'
      : null;

  factory TodoModel.fromJson(Map<String, dynamic> json) {
    return TodoModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      isDone: json['isDone'] as bool? ?? false,
      cover: json['cover'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
      updatedAt: json['updatedAt'] as String? ?? '',
    );
  }
}