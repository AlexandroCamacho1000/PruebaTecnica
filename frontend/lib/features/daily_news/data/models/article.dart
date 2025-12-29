import 'package:news_app_clean_architecture/features/daily_news/domain/entities/article.dart';

/// Article model for data layer serialization/deserialization
class ArticleModel extends ArticleEntity {
  final String? id;
  
  const ArticleModel({
    this.id,
    String? author,
    String? title,
    String? description,
    String? url,
    String? urlToImage,
    String? publishedAt,
    String? content,
    bool? published,
  }): super(
    id: id,
    author: author,
    title: title,
    description: description,
    url: url,
    urlToImage: urlToImage,
    publishedAt: publishedAt,
    content: content,
    published: published,
  );

  /// Create ArticleModel from JSON map
  factory ArticleModel.fromJson(Map<String, dynamic> json) {
    return ArticleModel(
      id: json['id']?.toString(),
      author: json['author']?.toString(),
      title: json['title']?.toString(),
      description: json['description']?.toString(),
      url: json['url']?.toString(),
      urlToImage: json['urlToImage']?.toString(),
      publishedAt: json['publishedAt']?.toString(),
      content: json['content']?.toString(),
      published: json['published'] as bool?,
    );
  }

  /// Convert ArticleModel to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'author': author,
      'title': title,
      'description': description,
      'url': url,
      'urlToImage': urlToImage,
      'publishedAt': publishedAt,
      'content': content,
      'published': published,
    };
  }
}