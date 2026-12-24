
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================
// MODEL SUBTASK
// ============================================================

class SubtaskItem {
  final String id;
  final String title;
  final bool isDone;

  const SubtaskItem({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'isDone': isDone,
    };
  }

  factory SubtaskItem.fromMap(Map<String, dynamic> map) {
    return SubtaskItem(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      isDone: map['isDone'] == true,
    );
  }

  SubtaskItem copyWith({bool? isDone}) {
    return SubtaskItem(
      id: id,
      title: title,
      isDone: isDone ?? this.isDone,
    );
  }
}

// ============================================================
// SUBTASK CHECKLIST WIDGET
// ============================================================

class SubtaskChecklist extends StatefulWidget {
  final String taskId;

  const SubtaskChecklist({
    super.key,
    required this.taskId,
  });

  @override
  State<SubtaskChecklist> createState() =>
      _SubtaskChecklistState();
}

class _SubtaskChecklistState extends State<SubtaskChecklist> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _controller =
      TextEditingController();

  bool _isAdding = false;

  static const Color _primary = Color(0xFFEF3340);
  static const Color _surface = Color(0xFF1A1A20);
  static const Color _muted = Color(0xFF9999A5);

  // ==========================================================
  // FIRESTORE REFERENCE
  // ==========================================================

  DocumentReference<Map<String, dynamic>> get _subtaskRef {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('subtasks')
        .doc(widget.taskId);
  }

  // ==========================================================
  // STREAM DATA
  // ==========================================================

  Stream<List<SubtaskItem>> _watchSubtasks() {
    if (_auth.currentUser == null) {
      return Stream.value([]);
    }

    return _subtaskRef.snapshots().map((snapshot) {
      final data = snapshot.data();
      final items = data?['items'];

      if (items is! List) {
        return <SubtaskItem>[];
      }

      return items
          .whereType<Map>()
          .map(
            (item) => SubtaskItem.fromMap(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList();
    });
  }

  // ==========================================================
  // TAMBAH SUBTASK
  // ==========================================================

  Future<void> _addSubtask() async {
    final title = _controller.text.trim();

    if (title.isEmpty || _isAdding) return;

    setState(() => _isAdding = true);

    try {
      final item = SubtaskItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
      );

      await _subtaskRef.set({
        'items': FieldValue.arrayUnion([item.toMap()]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _controller.clear();
    } catch (e) {
      debugPrint('Gagal menambahkan subtugas: $e');
      _showMessage('Gagal menambahkan subtugas.');
    } finally {
      if (mounted) {
        setState(() => _isAdding = false);
      }
    }
  }

  // ==========================================================
  // UPDATE STATUS SUBTASK
  // ==========================================================

  Future<void> _toggleSubtask(
    String subtaskId,
    bool isDone,
  ) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final ref = _subtaskRef;
        final snapshot = await transaction.get(ref);

        final data = snapshot.data() ?? {};
        final rawItems = data['items'];

        final items = rawItems is List
            ? rawItems
                .whereType<Map>()
                .map(
                  (item) => Map<String, dynamic>.from(item),
                )
                .toList()
            : <Map<String, dynamic>>[];

        final index = items.indexWhere(
          (item) => item['id']?.toString() == subtaskId,
        );

        if (index == -1) return;

        items[index]['isDone'] = isDone;

        transaction.set(
          ref,
          {
            'items': items,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      });
    } catch (e) {
      debugPrint('Gagal memperbarui subtugas: $e');
      _showMessage('Gagal memperbarui subtugas.');
    }
  }

  // ==========================================================
  // HAPUS SUBTASK
  // ==========================================================

  Future<void> _deleteSubtask(String subtaskId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final ref = _subtaskRef;
        final snapshot = await transaction.get(ref);

        final data = snapshot.data() ?? {};
        final rawItems = data['items'];

        final items = rawItems is List
            ? rawItems
                .whereType<Map>()
                .map(
                  (item) => Map<String, dynamic>.from(item),
                )
                .where(
                  (item) => item['id']?.toString() != subtaskId,
                )
                .toList()
            : <Map<String, dynamic>>[];

        transaction.set(
          ref,
          {
            'items': items,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      });
    } catch (e) {
      debugPrint('Gagal menghapus subtugas: $e');
      _showMessage('Gagal menghapus subtugas.');
    }
  }

  // ==========================================================
  // SNACKBAR
  // ==========================================================

  void _showMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);

    messenger?.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    // Material ditambahkan agar Checkbox, TextField,
    // FilledButton, dan komponen Material lainnya
    // memiliki Material ancestor.
    return Material(
      color: Colors.transparent,
      child: StreamBuilder<List<SubtaskItem>>(
        stream: _watchSubtasks(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            debugPrint(
              'Gagal memuat checklist: ${snapshot.error}',
            );

            return const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Gagal memuat checklist. Periksa koneksi.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          if (snapshot.connectionState ==
                  ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(
                  color: _primary,
                ),
              ),
            );
          }

          final items = snapshot.data ?? [];

          final completed = items
              .where((item) => item.isDone)
              .length;

          final progress = items.isEmpty
              ? 0.0
              : completed / items.length;

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.checklist_rounded,
                      color: _primary,
                      size: 21,
                    ),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text(
                        'Checklist Subtugas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '$completed/${items.length}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor:
                        const AlwaysStoppedAnimation(_primary),
                  ),
                ),

                const SizedBox(height: 14),

                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text(
                        'Belum ada subtugas.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                else
                  ...items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          Checkbox(
                            value: item.isDone,
                            activeColor: _primary,
                            side: const BorderSide(
                              color: _muted,
                            ),
                            onChanged: (value) {
                              _toggleSubtask(
                                item.id,
                                value ?? false,
                              );
                            },
                          ),
                          Expanded(
                            child: Text(
                              item.title,
                              style: TextStyle(
                                color: item.isDone
                                    ? _muted
                                    : Colors.white,
                                decoration: item.isDone
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Hapus subtugas',
                            onPressed: () =>
                                _deleteSubtask(item.id),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Tambah subtugas...',
                          hintStyle: const TextStyle(
                            color: _muted,
                            fontSize: 12,
                          ),
                          filled: true,
                          fillColor: Colors.black12,
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) => _addSubtask(),
                      ),
                    ),
                    const SizedBox(width: 9),
                    SizedBox(
                      height: 44,
                      width: 44,
                      child: FilledButton(
                        onPressed:
                            _isAdding ? null : _addSubtask,
                        style: FilledButton.styleFrom(
                          backgroundColor: _primary,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: _isAdding
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
