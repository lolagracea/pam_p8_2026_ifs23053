// lib/features/todos/todos_detail_screen.dart

import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/top_app_bar_widget.dart';

class TodosDetailScreen extends StatefulWidget {
  const TodosDetailScreen({super.key, required this.todoId});

  final String todoId;

  @override
  State<TodosDetailScreen> createState() => _TodosDetailScreenState();
}

class _TodosDetailScreenState extends State<TodosDetailScreen> {
  Uint8List? _coverPreviewBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final token = context.read<AuthProvider>().authToken ?? '';
    context.read<TodoProvider>().loadTodoById(
      authToken: token, todoId: widget.todoId,
    );
  }

  Future<void> _pickCover() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80, maxWidth: 1024);
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    setState(() => _coverPreviewBytes = bytes);

    final token = context.read<AuthProvider>().authToken ?? '';
    final provider = context.read<TodoProvider>();

    final success = await provider.updateCover(
      authToken: token,
      todoId: widget.todoId,
      // gunakan bytes untuk semua platform (Web, Android, iOS)
      imageBytes: bytes,
      imageFilename: picked.name,
    );

    if (!mounted) return;
    if (!success) {
      setState(() => _coverPreviewBytes = null);
      showAppSnackBar(context,
          message: provider.errorMessage, type: SnackBarType.error);
    } else {
      showAppSnackBar(context,
          message: 'Cover berhasil diperbarui.', type: SnackBarType.success);
    }
  }

  Future<void> _confirmDelete(BuildContext ctx) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (d) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Todo'),
        content: const Text('Apakah kamu yakin ingin menghapus todo ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final token = context.read<AuthProvider>().authToken ?? '';
      final success = await context.read<TodoProvider>().removeTodo(
        authToken: token, todoId: widget.todoId,
      );
      if (success && mounted) {
        showAppSnackBar(context,
            message: 'Todo berhasil dihapus.', type: SnackBarType.success);
        context.go(RouteConstants.todos);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    if (provider.status == TodoStatus.loading ||
        provider.status == TodoStatus.initial) {
      return const Scaffold(body: LoadingWidget());
    }

    if (provider.status == TodoStatus.error) {
      return Scaffold(
        body: AppErrorWidget(
            message: provider.errorMessage, onRetry: _loadData),
      );
    }

    final todo = provider.selectedTodo;
    if (todo == null) {
      return const Scaffold(
          body: Center(child: Text('Data tidak ditemukan.')));
    }

    return Scaffold(
      appBar: TopAppBarWidget(
        title: todo.title,
        showBackButton: true,
        menuItems: [
          TopAppBarMenuItem(
            text: 'Edit',
            icon: Icons.edit_outlined,
            onTap: () async {
              final edited = await context.push<bool>(
                RouteConstants.todosEdit(todo.id),
              );
              if (edited == true && mounted) _loadData();
            },
          ),
          TopAppBarMenuItem(
            text: 'Hapus',
            icon: Icons.delete_outline,
            isDestructive: true,
            onTap: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Cover ──
            GestureDetector(
              onTap: _pickCover,
              child: Container(
                height: 220,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Preview dengan Image.memory jika ada, lalu network
                      if (_coverPreviewBytes != null)
                        Image.memory(_coverPreviewBytes!, fit: BoxFit.cover)
                      else if (todo.urlCover != null)
                        Image.network(
                          todo.urlCover!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(Icons.image_not_supported_outlined,
                                size: 48,
                                color: colorScheme.onPrimaryContainer),
                          ),
                        )
                      else
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined,
                                  size: 52,
                                  color: colorScheme.onPrimaryContainer),
                              const SizedBox(height: 8),
                              Text(
                                'Ketuk untuk menambah cover',
                                style: TextStyle(
                                  color: colorScheme.onPrimaryContainer,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      // Edit overlay
                      if (todo.urlCover != null || _coverPreviewBytes != null)
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text('Ganti Cover',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Status & Title ──
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: todo.isDone
                        ? Colors.green.withOpacity(0.1)
                        : Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: todo.isDone ? Colors.green : Colors.amber,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        todo.isDone
                            ? Icons.check_circle_rounded
                            : Icons.pending_rounded,
                        color: todo.isDone ? Colors.green : Colors.amber.shade700,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        todo.isDone ? 'Selesai' : 'Belum Selesai',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: todo.isDone ? Colors.green : Colors.amber.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Deskripsi ──
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.description_outlined,
                            color: colorScheme.primary, size: 20),
                        const SizedBox(width: 8),
                        Text('Deskripsi',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      todo.description.isEmpty ? 'Tidak ada deskripsi.' : todo.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.6,
                        color: todo.description.isEmpty
                            ? colorScheme.onSurface.withOpacity(0.4)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Meta info ──
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _MetaRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Dibuat',
                      value: todo.createdAt,
                    ),
                    const Divider(height: 20),
                    _MetaRow(
                      icon: Icons.update_rounded,
                      label: 'Diperbarui',
                      value: todo.updatedAt,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const Spacer(),
        Text(value,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            )),
      ],
    );
  }
}
