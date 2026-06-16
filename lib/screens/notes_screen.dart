import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController noteController = TextEditingController();
  final searchController = TextEditingController();
  String searchText = "";

  Future<void> addNote() async {
    if (noteController.text.trim().isEmpty) {
      return;
    }

    String uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("notes")
        .add({
          "title": noteController.text.trim(),

          "createdAt": Timestamp.now(),
        });

    noteController.clear();
  }

  Future<void> deleteNote(String noteId) async {
    String uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("notes")
        .doc(noteId)
        .delete();
  }

  Future<void> updateNote(String noteId, String newTitle) async {
    String uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("notes")
        .doc(noteId)
        .update({"title": newTitle});
  }

  void showEditDialog(String noteId, String oldTitle) {
    final editController = TextEditingController(text: oldTitle);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Note"),

          content: TextField(controller: editController),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("Cancel"),
            ),

            ElevatedButton(
              onPressed: () async {
                await updateNote(noteId, editController.text.trim());

                if (!mounted) return;

                Navigator.pop(context);
              },

              child: const Text("Update"),
            ),
          ],
        );
      },
    );
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    String uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Notes"),

        actions: [
          IconButton(
            icon: const Icon(Icons.person),

            onPressed: () {
              Navigator.push(
                context,

                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),

          IconButton(onPressed: logout, icon: const Icon(Icons.logout)),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            TextField(
              controller: noteController,

              decoration: const InputDecoration(
                hintText: "Enter Note",

                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: addNote,

                child: const Text("Add Note"),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: searchController,

              decoration: const InputDecoration(
                hintText: "Search Notes",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),

              onChanged: (value) {
                setState(() {
                  searchText = value.toLowerCase();
                });
              },
            ),

            const SizedBox(height: 15),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection("users")
                    .doc(uid)
                    .collection("notes")
                    .orderBy("createdAt", descending: true)
                    .snapshots(),

                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text("No Notes Yet"));
                  }

                  final allNotes = snapshot.data!.docs;

                  final notes = allNotes.where((note) {
                    final title = note["title"].toString().toLowerCase();

                    return title.contains(searchText);
                  }).toList();

                  return ListView.builder(
                    itemCount: notes.length,

                    itemBuilder: (context, index) {
                      final note = notes[index];

                      return Card(
                        child: ListTile(
                          title: Text(note["title"]),

                          subtitle: Text(note["createdAt"].toDate().toString()),

                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,

                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),

                                onPressed: () {
                                  showEditDialog(note.id, note["title"]);
                                },
                              ),

                              IconButton(
                                icon: const Icon(Icons.delete),

                                onPressed: () {
                                  deleteNote(note.id);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
