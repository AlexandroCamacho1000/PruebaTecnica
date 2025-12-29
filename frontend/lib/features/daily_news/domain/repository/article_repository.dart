import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/daily_news/domain/entities/article.dart';

/// Repository interface for article data operations
abstract class ArticleRepository {
  /// Get news articles from remote source
  Future<DataState<List<ArticleEntity>>> getNewsArticles({bool forceRefresh = false});

  /// Database operations
  Future<List<ArticleEntity>> getSavedArticles();
  Future<void> saveArticle(ArticleEntity article);
  Future<void> removeArticle(ArticleEntity article);
  Future<void> updateArticle(ArticleEntity article);
}