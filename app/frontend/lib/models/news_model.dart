class NewsItem {
  final int id;
  final String title;
  final String? titleKk;
  final String? titleEn;
  final String content;
  final String? contentKk;
  final String? contentEn;
  final String date;
  final String image;

  NewsItem({
    required this.id,
    required this.title,
    required this.titleKk,
    required this.titleEn,
    required this.content,
    required this.contentKk,
    required this.contentEn,
    required this.date,
    required this.image,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      id: json['id'] as int,
      title: (json['title'] as String?) ?? '',
      titleKk: json['title_kk'] as String?,
      titleEn: json['title_en'] as String?,
      content: (json['content'] as String?) ?? '',
      contentKk: json['content_kk'] as String?,
      contentEn: json['content_en'] as String?,
      date: (json['date'] as String?) ?? '',
      image: (json['image'] as String?) ?? '',
    );
  }

  String localizedTitle(String langCode) {
    switch (langCode) {
      case 'kk':
        return (titleKk?.isNotEmpty ?? false) ? titleKk! : title;
      case 'en':
        return (titleEn?.isNotEmpty ?? false) ? titleEn! : title;
      default:
        return title;
    }
  }

  String localizedContent(String langCode) {
    switch (langCode) {
      case 'kk':
        return (contentKk?.isNotEmpty ?? false) ? contentKk! : content;
      case 'en':
        return (contentEn?.isNotEmpty ?? false) ? contentEn! : content;
      default:
        return content;
    }
  }
}
