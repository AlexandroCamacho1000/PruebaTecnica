import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/daily_news/domain/usecases/get_article.dart';
import 'package:news_app_clean_architecture/features/daily_news/presentation/bloc/article/remote/remote_article_event.dart';
import 'package:news_app_clean_architecture/features/daily_news/presentation/bloc/article/remote/remote_article_state.dart';

/// Bloc for managing remote article data (Firestore)
class RemoteArticlesBloc extends Bloc<RemoteArticlesEvent, RemoteArticlesState> {
  
  final GetArticleUseCase _getArticleUseCase;
  
  RemoteArticlesBloc(this._getArticleUseCase) : super(const RemoteArticlesLoading()) {
    on<GetArticles>(onGetArticles);
    on<RefreshArticles>(onGetArticles);
  }

  /// Handle GetArticles and RefreshArticles events
  void onGetArticles(RemoteArticlesEvent event, Emitter<RemoteArticlesState> emit) async {
    // Determine if it's a forced refresh
    final forceRefresh = event is RefreshArticles;
    
    try {
      final dataState = await _getArticleUseCase.call(params: forceRefresh);
      
      if (dataState is DataSuccess) {
        if (dataState.data != null) {
          emit(RemoteArticlesDone(dataState.data!));
        } else {
          emit(const RemoteArticlesDone([]));
        }
      } 
      
      else if (dataState is DataFailed) {
        emit(RemoteArticlesError(
          dataState.error ?? DioException(
            requestOptions: RequestOptions(path: '/articles'),
            error: 'Unknown error in DataFailed',
            type: DioExceptionType.unknown,
          )
        ));
      }
      
    } catch (e) {
      emit(RemoteArticlesError(
        DioException(
          requestOptions: RequestOptions(path: '/articles'),
          error: e.toString(),
          type: DioExceptionType.unknown,
        )
      ));
    }
  }
}