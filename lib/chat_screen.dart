import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class ChatScreen extends StatefulWidget {
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final user = FirebaseAuth.instance.currentUser;
  final messageController = TextEditingController();
  final firestore = FirebaseFirestore.instance;

  String? selectedUserId;
  String? selectedUserEmail;

  Future<void> sendMessage() async {
    if (messageController.text.trim().isEmpty || selectedUserId == null) return;

    await firestore.collection('messages').add({
      'text': messageController.text.trim(),
      'senderId': user!.uid,
      'senderEmail': user!.email,
      'receiverId': selectedUserId,
      'receiverEmail': selectedUserEmail,
      'timestamp': FieldValue.serverTimestamp(),
    });

    messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    // Liste des contacts si aucun utilisateur sélectionné
    if (selectedUserId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text("Sélectionner un contact"),
          actions: [
            IconButton(
              icon: Icon(Icons.logout),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => LoginScreen()),
                );
              },
            ),
          ],
        ),
        body: Column(
          children: [
            SizedBox(height: 20),
            Image.asset(
              'assets/images/logo.png',
              height: 80, // petit logo en haut
            ),
            SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: firestore.collection('users').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return Center(child: CircularProgressIndicator());

                  final users =
                  snapshot.data!.docs.where((u) => u.id != user!.uid).toList();

                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final u = users[index];
                      return Card(
                        margin:
                        EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                              child: Text(u['email'][0].toUpperCase())),
                          title: Text(u['email']),
                          onTap: () {
                            setState(() {
                              selectedUserId = u.id;
                              selectedUserEmail = u['email'];
                            });
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    // Chat avec utilisateur sélectionné
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(child: Text(selectedUserEmail![0].toUpperCase())),
            SizedBox(width: 8),
            Text(selectedUserEmail ?? ''),
          ],
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            setState(() {
              selectedUserId = null;
            });
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: firestore
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return Center(child: CircularProgressIndicator());

                final allMessages = snapshot.data!.docs;
                final messages = allMessages.where((msg) {
                  final sender = msg['senderId'];
                  final receiver = msg['receiverId'];
                  return (sender == user!.uid && receiver == selectedUserId) ||
                      (sender == selectedUserId && receiver == user!.uid);
                }).toList();

                return ListView.builder(
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message['senderId'] == user!.uid;

                    return Container(
                      margin:
                      EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                      child: Align(
                        alignment:
                        isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              vertical: 10, horizontal: 14),
                          decoration: BoxDecoration(
                            color: isMe ? Colors.blueAccent : Colors.grey[300],
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(12),
                              topRight: Radius.circular(12),
                              bottomLeft:
                              isMe ? Radius.circular(12) : Radius.circular(0),
                              bottomRight:
                              isMe ? Radius.circular(0) : Radius.circular(12),
                            ),
                          ),
                          child: Text(
                            message['text'],
                            style: TextStyle(
                              color: isMe ? Colors.white : Colors.black87,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Zone de saisie
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    decoration: InputDecoration(
                      hintText: "Écrire un message...",
                      fillColor: Colors.grey[200],
                      filled: true,
                      contentPadding:
                      EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Colors.blueAccent,
                  child: IconButton(
                    icon: Icon(Icons.send, color: Colors.white),
                    onPressed: sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
