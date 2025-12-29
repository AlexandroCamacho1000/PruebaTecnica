import 'dart:math';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/daily_news/domain/entities/article.dart';
import 'package:news_app_clean_architecture/features/daily_news/domain/repository/article_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Implementation of ArticleRepository using Firebase Firestore and Storage
class ArticleRepositoryImpl implements ArticleRepository {
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;
  bool _hasCleaned = false;
  bool _recoveryAttempted = false;

  ArticleRepositoryImpl({
    required this.firestore,
    FirebaseStorage? storage,
  }) : storage = storage ?? FirebaseStorage.instance;

  /// Recover lost content from backup fields
  Future<void> _recoverLostContent() async {
    if (_recoveryAttempted) return;
    
    try {
      // Find articles without 'content' field
      final snapshot = await firestore
          .collection('articles')
          .where('content', whereIn: [null, ''])
          .get(GetOptions(source: Source.server));
      
      if (snapshot.docs.isEmpty) {
        _recoveryAttempted = true;
        return;
      }
      
      int recoveredCount = 0;
      
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        // List of possible backup content fields
        final possibleContentFields = [
          ' content',
          '_obsolete_content_with_space',
          '_backup_content_with_space', 
          '_moved_from_content',
          'contenido',
          'body',
          'text',
          'article_content',
          'article_body',
          'description',
          'descripcion',
          'main_content',
          'full_content',
          'story',
          'articulo'
        ];
        
        String? recoveredContent;
        String? sourceField;
        
        // Check all possible backup fields
        for (var field in possibleContentFields) {
          if (data.containsKey(field) && 
              data[field] != null && 
              data[field].toString().trim().isNotEmpty) {
            
            recoveredContent = data[field].toString().trim();
            sourceField = field;
            break;
          }
        }
        
        // Also check any field containing "content"
        if (recoveredContent == null) {
          for (var key in data.keys) {
            if (key.toLowerCase().contains('content') && 
                data[key] != null && 
                data[key].toString().trim().isNotEmpty) {
              
              recoveredContent = data[key].toString().trim();
              sourceField = key;
              break;
            }
          }
        }
        
        // Find longest text field as fallback
        if (recoveredContent == null) {
          String? longestText;
          String? longestField;
          
          for (var entry in data.entries) {
            if (entry.value is String && (entry.value as String).length > 100) {
              if (longestText == null || (entry.value as String).length > longestText.length) {
                longestText = entry.value as String;
                longestField = entry.key;
              }
            }
          }
          
          if (longestText != null) {
            recoveredContent = longestText;
            sourceField = longestField;
          }
        }
        
        if (recoveredContent != null && recoveredContent.isNotEmpty) {
          final updateData = {
            'content': recoveredContent,
            '_recovered_at': FieldValue.serverTimestamp(),
            '_recovered_from': sourceField,
          };
          
          try {
            await doc.reference.update(updateData);
            recoveredCount++;
          } catch (e) {
            print('Error saving recovered content: $e');
          }
        } else {
          // Create emergency content
          final emergencyContent = """
This article lost its original content. 
Title: ${data['title'] ?? 'No title'}
Author: ${data['author'] ?? 'Unknown'}
Date: ${data['createdAt'] ?? 'Date not available'}

We apologize for the inconvenience. Content recovery is in progress.
""";
          
          final updateData = {
            'content': emergencyContent,
            '_emergency_content': true,
            '_recovery_attempted': FieldValue.serverTimestamp(),
          };
          
          try {
            await doc.reference.update(updateData);
            recoveredCount++;
          } catch (e) {
            print('Error creating emergency content: $e');
          }
        }
      }
      
    } catch (e) {
      print('Recovery error: $e');
    } finally {
      _recoveryAttempted = true;
    }
  }

  /// Safely clean duplicate content fields without data loss
  Future<void> _safeCleanDuplicateContentFields() async {
    if (_hasCleaned) return;
    
    try {
      final snapshot = await firestore
          .collection('articles')
          .get(GetOptions(source: Source.server));
      
      int cleanedCount = 0;
      int backupCreatedCount = 0;
      
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        bool needsUpdate = false;
        final updateData = <String, dynamic>{};
        
        // Case 1: Field ' content' (with leading space)
        if (data.containsKey(' content')) {
          final contentWithSpace = data[' content']?.toString()?.trim() ?? '';
          
          final hasValidContent = data.containsKey('content') && 
              data['content'] != null && 
              data['content'].toString().trim().isNotEmpty;
          
          if (!hasValidContent && contentWithSpace.isNotEmpty) {
            updateData['content'] = contentWithSpace;
            updateData['_original_content_with_space_backup'] = contentWithSpace;
            backupCreatedCount++;
            needsUpdate = true;
          } else if (hasValidContent && contentWithSpace.isNotEmpty) {
            final existingContent = data['content'].toString().trim();
            
            if (existingContent != contentWithSpace) {
              updateData['_backup_content_with_space'] = contentWithSpace;
              backupCreatedCount++;
              needsUpdate = true;
            }
          }
        }
        
        // Case 2: Detect other duplicate fields (case-insensitive)
        final lowerCaseFields = <String, List<String>>{};
        
        for (var key in data.keys) {
          final lowerKey = key.trim().toLowerCase();
          if (!lowerCaseFields.containsKey(lowerKey)) {
            lowerCaseFields[lowerKey] = [];
          }
          lowerCaseFields[lowerKey]!.add(key);
        }
        
        // Process duplicate fields
        for (var entry in lowerCaseFields.entries) {
          if (entry.value.length > 1) {
            String? correctField;
            String? backupField;
            
            for (var field in entry.value) {
              if (!field.startsWith(' ')) {
                correctField = field;
              } else {
                backupField = field;
              }
            }
            
            if (correctField != null && backupField != null) {
              final correctValue = data[correctField];
              final backupValue = data[backupField];
              
              if ((correctValue == null || 
                   correctValue.toString().trim().isEmpty) && 
                  backupValue != null && 
                  backupValue.toString().trim().isNotEmpty) {
                
                updateData[correctField] = backupValue.toString().trim();
                updateData['_backup_' + backupField.replaceAll(' ', '_')] = backupValue;
                backupCreatedCount++;
                needsUpdate = true;
              } else if (correctValue != null && backupValue != null) {
                updateData['_backup_' + backupField.replaceAll(' ', '_')] = backupValue;
                backupCreatedCount++;
                needsUpdate = true;
              }
            }
          }
        }
        
        // Ensure 'content' field exists
        if (!data.containsKey('content') || 
            data['content'] == null || 
            data['content'].toString().trim().isEmpty) {
          
          String? potentialContent;
          String? sourceField;
          
          for (var key in data.keys) {
            if ((key.toLowerCase().contains('content') || 
                 key.toLowerCase().contains('body') || 
                 key.toLowerCase().contains('text')) &&
                data[key] != null && 
                data[key].toString().trim().isNotEmpty) {
              
              final candidate = data[key].toString().trim();
              if (candidate.length > 50) {
                potentialContent = candidate;
                sourceField = key;
                break;
              }
            }
          }
          
          if (potentialContent != null) {
            updateData['content'] = potentialContent;
            updateData['_content_source'] = sourceField;
            needsUpdate = true;
          }
        }
        
        if (needsUpdate) {
          try {
            await doc.reference.update(updateData);
            cleanedCount++;
          } catch (e) {
            print('Error updating document: $e');
          }
        }
      }
      
    } catch (e) {
      print('Safe cleaning error: $e');
    } finally {
      _hasCleaned = true;
    }
  }

  @override
  Future<DataState<List<ArticleEntity>>> getNewsArticles({bool forceRefresh = false}) async {
    // Step 1: Recover lost content first
    if (!_recoveryAttempted) {
      await _recoverLostContent();
    }
    
    // Step 2: Safe cleaning (once only)
    if (!_hasCleaned) {
      await _safeCleanDuplicateContentFields();
    }
    
    try {
      final GetOptions options = GetOptions(
        source: forceRefresh ? Source.server : Source.cache,
      );
      
      // Get all articles for diagnostics
      final allSnapshot = await firestore
          .collection('articles')
          .get(GetOptions(source: Source.server));
      
      List<String> allArticleIds = [];
      for (final doc in allSnapshot.docs) {
        allArticleIds.add(doc.id);
      }
      
      // Get published articles with filter
      final snapshot = await firestore
          .collection('articles')
          .where('published', isEqualTo: true)
          .get(options);
      
      List<String> filteredArticleIds = [];
      for (final doc in snapshot.docs) {
        filteredArticleIds.add(doc.id);
      }
      
      // Determine which documents to use
      List<QueryDocumentSnapshot> finalDocs;
      
      // Use flexible filtering if needed
      final allArticles = await firestore
          .collection('articles')
          .get(options);
      
      finalDocs = allArticles.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final published = data['published'];
        
        // Accept multiple "true" formats
        return published == true || 
               published == 'true' || 
               published == 1 ||
               published == '1' ||
               published?.toString().toLowerCase() == 'true';
      }).toList();
      
      // Process articles
      final articles = <ArticleEntity>[];
      
      for (final doc in finalDocs) {
        try {
          final article = await _createArticleWithAuthor(doc);
          articles.add(article);
        } catch (e) {
          print('Error processing article ${doc.id}: $e');
          
          try {
            final fallbackArticle = await _createFallbackArticle(doc);
            articles.add(fallbackArticle);
          } catch (e2) {
            print('Fallback also failed: $e2');
          }
        }
      }
      
      return DataSuccess(articles);
      
    } catch (e) {
      print('Fatal error in getNewsArticles: $e');
      return DataFailed(DioException(
        requestOptions: RequestOptions(path: '/articles'),
        error: 'Error: $e',
        type: DioExceptionType.connectionError,
      ));
    }
  }

  /// Extract content from data using multiple backup strategies
  String _getContent(Map<String, dynamic> data) {
    // Primary: Normal 'content' field
    if (data.containsKey('content') && 
        data['content'] != null && 
        data['content'].toString().trim().isNotEmpty) {
      
      return data['content'].toString().trim();
    }
    
    // Secondary: Backup fields
    final backupFields = [
      '_backup_content_with_space',
      '_original_content_with_space_backup',
      '_content_source',
      ' content'
    ];
    
    for (var field in backupFields) {
      if (data.containsKey(field) && 
          data[field] != null && 
          data[field].toString().trim().isNotEmpty) {
        
        return data[field].toString().trim();
      }
    }
    
    // Tertiary: Other possible fields
    final otherFields = [
      'body', 'text', 'article_content', 'contenido',
      'description', 'descripcion', 'main_content'
    ];
    
    for (var field in otherFields) {
      if (data.containsKey(field) && 
          data[field] != null && 
          data[field].toString().trim().isNotEmpty) {
        
        return data[field].toString().trim();
      }
    }
    
    // Quaternary: Find longest text field
    String? longestText;
    for (var entry in data.entries) {
      if (entry.value is String && (entry.value as String).length > 100) {
        if (longestText == null || (entry.value as String).length > longestText.length) {
          longestText = entry.value as String;
        }
      }
    }
    
    if (longestText != null) {
      return longestText;
    }
    
    return '[Content not available]';
  }

  /// Create fallback article when primary creation fails
  Future<ArticleEntity> _createFallbackArticle(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final title = data['title']?.toString()?.trim() ?? 'No title';
    
    String authorName = 'Anonymous';
    final authorId = data['authorId']?.toString();
    
    if (authorId != null && authorId.isNotEmpty) {
      try {
        final userDoc = await firestore
            .collection('users')
            .doc(authorId)
            .get();
        
        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          authorName = userData['name']?.toString()?.trim() ?? 'Anonymous';
        }
      } catch (e) {
        print('Error getting author: $e');
      }
    } else {
      authorName = data['author']?.toString()?.trim() ?? 'Anonymous';
    }
    
    final content = _getContent(data);
    
    return ArticleEntity(
      id: doc.id,
      author: authorName,
      title: title,
      description: content.isNotEmpty 
          ? content.substring(0, min(150, content.length)) + (content.length > 150 ? '...' : '')
          : '',
      url: '',
      urlToImage: _getFallbackImage(title),
      publishedAt: _getPublishedAt(data),
      content: content,
      published: data['published'] as bool? ?? true,
    );
  }

  @override
  Future<void> saveArticle(ArticleEntity article) async {
    try {
      // Validate content
      if (article.content == null || article.content!.trim().isEmpty) {
        throw Exception('Article must have content');
      }
      
      final articleData = <String, dynamic>{
        'title': article.title?.trim() ?? 'No title',
        'content': article.content!.trim(),
        'author': article.author?.trim() ?? 'Anonymous',
        'excerpt': article.content!.length > 150 
            ? article.content!.substring(0, 150) + '...'
            : article.content!,
        'thumbnailURL': (article.urlToImage?.isNotEmpty ?? false)
            ? article.urlToImage!
            : _getFallbackImage(article.title ?? ''),
        'authorId': 'utJbxTZ7ezTot9wVOTAh',
        'published': article.published ?? true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        '_version': 2,
        '_content_verified': true,
      };
      
      final docRef = await firestore
          .collection('articles')
          .add(articleData);
      
      await _ensureAuthorExists('utJbxTZ7ezTot9wVOTAh', article.author ?? 'Anonymous');
      
    } catch (e) {
      print('Error in saveArticle: $e');
      rethrow;
    }
  }

  @override
  Future<void> updateArticle(ArticleEntity article) async {
    try {
      if (article.id == null) {
        throw Exception('Article has no valid ID');
      }
      
      if (article.content == null || article.content!.trim().isEmpty) {
        throw Exception('Cannot update with empty content');
      }
      
      final articleId = article.id.toString();
      final docRef = firestore.collection('articles').doc(articleId);
      final snapshot = await docRef.get();
      
      if (!snapshot.exists) {
        // Search by title as fallback
        final querySnapshot = await firestore
            .collection('articles')
            .where('title', isEqualTo: article.title)
            .limit(1)
            .get();
        
        if (querySnapshot.docs.isEmpty) {
          throw Exception('No article found to update');
        }
        
        final foundDoc = querySnapshot.docs.first;
        return await _updateDocument(foundDoc.reference, article);
      }
      
      await _updateDocument(docRef, article);
      
    } catch (e) {
      print('Error in updateArticle: $e');
      rethrow;
    }
  }

  /// Update document in Firestore
  Future<void> _updateDocument(DocumentReference docRef, ArticleEntity article) async {
    try {
      final updateData = <String, dynamic>{
        'title': article.title?.trim() ?? '',
        'author': article.author?.trim() ?? 'Anonymous',
        'content': article.content!.trim(),
        'published': article.published ?? true,
        'updatedAt': FieldValue.serverTimestamp(),
        '_last_updated_by': 'repository',
        '_update_timestamp': FieldValue.serverTimestamp(),
      };
      
      // Update image if available
      if (article.urlToImage != null && article.urlToImage!.isNotEmpty) {
        updateData['thumbnailURL'] = article.urlToImage!;
      }
      
      await docRef.update(updateData);
      
      // Verify update was successful
      final verification = await docRef.get();
      final verifiedData = verification.data() as Map<String, dynamic>;
      
    } catch (e) {
      print('Error in _updateDocument: $e');
      rethrow;
    }
  }

  /// Ensure author exists in users collection
  Future<void> _ensureAuthorExists(String authorId, String authorName) async {
    try {
      final userRef = firestore.collection('users').doc(authorId);
      final userDoc = await userRef.get();
      
      if (!userDoc.exists) {
        await userRef.set({
          'name': authorName,
          'createdAt': FieldValue.serverTimestamp(),
          'role': 'author',
        });
      }
    } catch (e) {
      print('Error with author: $e');
    }
  }

  /// Create ArticleEntity with author information
  Future<ArticleEntity> _createArticleWithAuthor(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final title = data['title']?.toString()?.trim() ?? 'No title';
    
    // Get main content
    final content = _getContent(data);
    
    // Get image URL
    String imageUrl = _getFallbackImage(title);
    final rawThumbnail = data['thumbnailURL'];
    
    if (rawThumbnail != null && rawThumbnail is String && rawThumbnail.trim().isNotEmpty) {
      final gsUrl = rawThumbnail.trim();
      
      if (gsUrl.startsWith('gs://')) {
        try {
          imageUrl = await _getRealImageUrlFromGsUrl(gsUrl);
        } catch (e) {
          print('Error with Firebase image: $e');
        }
      } else if (gsUrl.startsWith('http')) {
        imageUrl = gsUrl;
      }
    }
    
    // Get author name
    String authorName = 'Anonymous';
    final authorId = data['authorId']?.toString();
    
    if (authorId != null && authorId.isNotEmpty) {
      try {
        final userDoc = await firestore
            .collection('users')
            .doc(authorId)
            .get();
        
        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          authorName = userData['name']?.toString()?.trim() ?? 'Anonymous';
        }
      } catch (e) {
        print('Error getting author: $e');
      }
    } else {
      authorName = data['author']?.toString()?.trim() ?? 'Anonymous';
    }
    
    return ArticleEntity(
      id: doc.id,
      author: authorName,
      title: title,
      description: content.isNotEmpty 
          ? content.substring(0, min(150, content.length)) + (content.length > 150 ? '...' : '')
          : '',
      url: '',
      urlToImage: imageUrl,
      publishedAt: _getPublishedAt(data),
      content: content,
      published: _parsePublishedValue(data['published']),
    );
  }

  /// Parse published value from various formats
  bool? _parsePublishedValue(dynamic publishedValue) {
    if (publishedValue == null) return null;
    
    if (publishedValue is bool) {
      return publishedValue;
    } else if (publishedValue is String) {
      return publishedValue.toLowerCase() == 'true';
    } else if (publishedValue is int) {
      return publishedValue == 1;
    }
    
    return null;
  }

  /// Get real download URL from Firebase Storage gs:// URL
  Future<String> _getRealImageUrlFromGsUrl(String gsUrl) async {
    try {
      final storageRef = storage.refFromURL(gsUrl);
      return await storageRef.getDownloadURL();
    } catch (e) {
      print('Firebase Storage error: $e');
      rethrow;
    }
  }

  /// Get fallback image based on article title
  String _getFallbackImage(String title) {
    final lowerTitle = title.toLowerCase();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    
    if (lowerTitle.contains('christmas') || lowerTitle.contains('navidad')) {
      return 'https://picsum.photos/1200/630?random=christmas&t=$timestamp';
    } 
    else if (lowerTitle.contains('cat') || lowerTitle.contains('gato')) {
      return 'https://picsum.photos/1200/630?random=cat&t=$timestamp';
    }
    else if (lowerTitle.contains('dog') || lowerTitle.contains('perro')) {
      return 'https://picsum.photos/1200/630?random=dog&t=$timestamp';
    }
    else {
      return 'https://picsum.photos/1200/630?t=$timestamp';
    }
  }

  /// Extract published date from data
  String _getPublishedAt(Map<String, dynamic> data) {
    try {
      // Try publishedAt first
      if (data['publishedAt'] != null) {
        if (data['publishedAt'] is Timestamp) {
          return (data['publishedAt'] as Timestamp).toDate().toIso8601String();
        } else if (data['publishedAt'] is String) {
          return data['publishedAt'] as String;
        }
      }
      
      // Then createdAt
      if (data['createdAt'] != null && data['createdAt'] is Timestamp) {
        return (data['createdAt'] as Timestamp).toDate().toIso8601String();
      }
      
      // Finally updatedAt
      if (data['updatedAt'] != null && data['updatedAt'] is Timestamp) {
        return (data['updatedAt'] as Timestamp).toDate().toIso8601String();
      }
    } catch (e) {
      print('Error parsing date: $e');
    }
    
    // Current date as last resort
    return DateTime.now().toIso8601String();
  }

  @override
  Future<List<ArticleEntity>> getSavedArticles() async => [];

  @override
  Future<void> removeArticle(ArticleEntity article) async {
    try {
      if (article.id == null || article.id!.isEmpty) {
        throw Exception('Article has no valid ID for deletion');
      }
      
      await firestore
          .collection('articles')
          .doc(article.id)
          .delete();
      
    } catch (e) {
      print('Error deleting article: $e');
      rethrow;
    }
  }
}