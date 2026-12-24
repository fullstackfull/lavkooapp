import 'package:flutter/material.dart';
import 'entities/news_model.dart';

class NewsProvider extends ChangeNotifier {
  List<NewsModel> _newsPosts = [];
  List<NewsModel> _favoritePosts = [];
  final bool _isLoading = false;

  List<NewsModel> get newsPosts => _newsPosts;
  List<NewsModel> get favoritePosts => _favoritePosts;
  bool get isLoading => _isLoading;

  /// The feed of the old brand's site is not read: its posts are the words of another company in another country, and the platform publishes no news of its own.
  /// The screens keep their empty list and their favourites until a feed of the platform is given to them here.
  Future<void> fetchNews() async {
    _newsPosts = [];
    notifyListeners();
  }

  void toggleFavorite(NewsModel post) {
    final index = _favoritePosts.indexWhere((p) => p.id == post.id);
    if (index >= 0) {
      _favoritePosts.removeAt(index);
    } else {
      _favoritePosts.add(post);
    }
    notifyListeners();
  }

  bool isFavorite(int id) {
    return _favoritePosts.any((p) => p.id == id);
  }
}
