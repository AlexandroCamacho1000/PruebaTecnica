import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../domain/entities/article.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/article/remote/remote_article_bloc.dart';
import '../../bloc/article/remote/remote_article_event.dart';

/// Screen for editing existing articles
class EditArticlePage extends StatefulWidget {
  final ArticleEntity article;
  
  const EditArticlePage({
    Key? key,
    required this.article,
  }) : super(key: key);

  @override
  State<EditArticlePage> createState() => _EditArticlePageState();
}

class _EditArticlePageState extends State<EditArticlePage> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _authorController;
  bool _isLoading = false;
  
  @override
  void initState() {
    super.initState();
    
    // Determine final content to display
    String finalContent = widget.article.content ?? '';
    
    if ((finalContent.isEmpty || finalContent == 'null') && 
        widget.article.description != null) {
      finalContent = widget.article.description!;
    }
    
    _titleController = TextEditingController(text: widget.article.title ?? '');
    _contentController = TextEditingController(text: finalContent);
    _authorController = TextEditingController(text: widget.article.author ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  /// Save changes to Firestore
  Future<void> _saveChanges() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    
    try {
      if (widget.article.id == null || widget.article.id.toString().isEmpty) {
        throw Exception('Article has no valid ID');
      }
      
      final articleId = widget.article.id.toString();
      DocumentReference? docRef;
      String? foundDocId;
      
      // Try direct ID search first
      if (articleId.isNotEmpty) {
        final directRef = FirebaseFirestore.instance.collection('articles').doc(articleId);
        final directSnapshot = await directRef.get();
        
        if (directSnapshot.exists) {
          docRef = directRef;
          foundDocId = articleId;
        }
      }
      
      // Search by title if ID not found
      if (docRef == null) {
        final title = _titleController.text.trim();
        if (title.isNotEmpty) {
          final querySnapshot = await FirebaseFirestore.instance
              .collection('articles')
              .where('title', isEqualTo: title)
              .limit(1)
              .get();
          
          if (querySnapshot.docs.isNotEmpty) {
            docRef = querySnapshot.docs.first.reference;
            foundDocId = querySnapshot.docs.first.id;
          }
        }
      }
      
      // Search by original title as fallback
      if (docRef == null && widget.article.title != null) {
        final originalTitle = widget.article.title!.trim();
        if (originalTitle.isNotEmpty) {
          final querySnapshot = await FirebaseFirestore.instance
              .collection('articles')
              .where('title', isEqualTo: originalTitle)
              .limit(1)
              .get();
          
          if (querySnapshot.docs.isNotEmpty) {
            docRef = querySnapshot.docs.first.reference;
            foundDocId = querySnapshot.docs.first.id;
          }
        }
      }
      
      if (docRef == null) {
        throw Exception('Could not find article in Firestore');
      }
      
      await _updateDocument(docRef);
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Update document in Firestore
  Future<void> _updateDocument(DocumentReference docRef) async {
    try {
      final updateData = {
        'title': _titleController.text.trim(),
        'author': _authorController.text.trim(),
        'content': _contentController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      await docRef.update(updateData);
      
      if (context.mounted) {
        final bloc = context.read<RemoteArticlesBloc>();
        bloc.add(RefreshArticles());
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Article updated. Reloading list...'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        
        await Future.delayed(const Duration(seconds: 1));
        Navigator.pop(context, true);
      }
      
    } catch (e) {
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Article'),
        backgroundColor: Colors.deepOrange,
        actions: [
          _isLoading
              ? const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.save, color: Colors.white),
                  onPressed: _saveChanges,
                  tooltip: 'Save to Firestore',
                ),
        ],
      ),
      body: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Title:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _titleController,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                  hintText: 'Enter title...',
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            const Text(
              'Author:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _authorController,
                style: const TextStyle(fontSize: 16),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                  hintText: 'Author name...',
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            Row(
              children: [
                const Text(
                  'Content:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _contentController.text.isEmpty ? Colors.orange[100] : Colors.green[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_contentController.text.length} characters',
                    style: TextStyle(
                      fontSize: 12,
                      color: _contentController.text.isEmpty ? Colors.orange[800] : Colors.green[800],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: _contentController,
                  maxLines: null,
                  expands: true,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                    hintText: 'Write article content here...',
                    alignLabelWithHint: true,
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            Center(
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  minimumSize: const Size(250, 50),
                ),
                child: _isLoading
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                          SizedBox(width: 10),
                          Text('Saving changes...', style: TextStyle(fontSize: 16, color: Colors.white)),
                        ],
                      )
                    : const Text(
                        'SAVE CHANGES TO FIRESTORE',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
              ),
            ),
            
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Article Information:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 5),
                  Text('Local ID: ${widget.article.id ?? "Not available"}', style: const TextStyle(fontSize: 12)),
                  Text('Original title: "${widget.article.title}"', style: const TextStyle(fontSize: 12)),
                  Text('Original author: "${widget.article.author}"', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}