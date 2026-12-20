
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _todoController = TextEditingController();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  // Menambahkan tugas
  Future<void> _addTodo() async {
    final user = _auth.currentUser;
    final task = _todoController.text.trim();

    if (user != null && task.isNotEmpty) {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('todos')
          .add({
        'task': task,
        'createdAt': Timestamp.now(),
        'isDone': false,
      });

      _todoController.clear();
    }
  }

  // Mengubah status tugas
  Future<void> _updateTodoStatus(
    DocumentReference<Map<String, dynamic>> reference,
    bool isDone,
  ) async {
    await reference.update({
      'isDone': isDone,
    });
  }

  @override
  void dispose() {
    _todoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Tugas'),
        actions: [
          IconButton(
            onPressed: () async {
              await _auth.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore
                  .collection('users')
                  .doc(user.uid)
                  .collection('todos')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),

              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada tugas'),
                  );
                }

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();

                    final isDone =
                        data['isDone'] as bool? ?? false;

                    return ListTile(
                      // CHECKBOX SELESAI
                      leading: Checkbox(
                        value: isDone,
                        onChanged: (value) {
                          if (value != null) {
                            _updateTodoStatus(
                              doc.reference,
                              value,
                            );
                          }
                        },
                      ),

                      // NAMA TUGAS
                      title: Text(
                        data['task'] as String? ?? '',
                        style: TextStyle(
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color:
                              isDone ? Colors.grey : null,
                        ),
                      ),

                      // HAPUS TUGAS
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          doc.reference.delete();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // INPUT TUGAS
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _todoController,
                    decoration: const InputDecoration(
                      hintText: 'Masukkan tugas baru',
                    ),
                    onSubmitted: (_) => _addTodo(),
                  ),
                ),

                IconButton(
                  onPressed: _addTodo,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
