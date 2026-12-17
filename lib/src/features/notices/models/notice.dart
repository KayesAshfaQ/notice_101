import 'package:equatable/equatable.dart';

enum NoticeCategory {
  classes,
  exams,
  general;

  static NoticeCategory fromName(String name) => NoticeCategory.values
      .firstWhere((c) => c.name == name, orElse: () => NoticeCategory.general);
}

/// What the filter chips can select.
enum NoticeFilter { all, unread, exams, classes, general }

class Notice extends Equatable {
  const Notice({
    required this.id,
    required this.category,
    required this.titleEn,
    required this.titleBn,
    required this.bodyEn,
    required this.bodyBn,
    required this.publishedAt,
    required this.isRead,
    this.link,
  });

  factory Notice.fromJson(Map<String, dynamic> json) => Notice(
    id: json['id'] as String,
    category: NoticeCategory.fromName(json['category'] as String),
    titleEn: json['title_en'] as String,
    titleBn: json['title_bn'] as String,
    bodyEn: json['body_en'] as String,
    bodyBn: json['body_bn'] as String,
    publishedAt: DateTime.parse(json['published_at'] as String),
    isRead: json['is_read'] as bool,
    link: json['link'] as String?,
  );

  final String id;
  final NoticeCategory category;
  final String titleEn;
  final String titleBn;
  final String bodyEn;
  final String bodyBn;
  final DateTime publishedAt;
  final bool isRead;
  final String? link;

  Notice copyWith({bool? isRead}) => Notice(
    id: id,
    category: category,
    titleEn: titleEn,
    titleBn: titleBn,
    bodyEn: bodyEn,
    bodyBn: bodyBn,
    publishedAt: publishedAt,
    isRead: isRead ?? this.isRead,
    link: link,
  );

  String title(String languageCode) => languageCode == 'bn' ? titleBn : titleEn;
  String body(String languageCode) => languageCode == 'bn' ? bodyBn : bodyEn;
  bool get hasLink => link != null && link!.isNotEmpty;

  @override
  bool get stringify => true;

  @override
  List<Object?> get props => [
    id,
    category,
    titleEn,
    titleBn,
    bodyEn,
    bodyBn,
    publishedAt,
    isRead,
    link,
  ];
}

/// What one fetch returns: the notices plus the server's clock, which the UI
/// uses to show labels like "2 h ago".
class NoticeFeed extends Equatable {
  const NoticeFeed({required this.serverTime, required this.notices});

  final DateTime serverTime;
  final List<Notice> notices;

  NoticeFeed copyWith({DateTime? serverTime, List<Notice>? notices}) =>
      NoticeFeed(
        serverTime: serverTime ?? this.serverTime,
        notices: notices ?? this.notices,
      );

  @override
  bool get stringify => true;

  @override
  List<Object?> get props => [serverTime, notices];
}
