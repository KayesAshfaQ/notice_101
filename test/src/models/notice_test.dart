import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/src/features/notices/models/notice.dart';

void main() {
  final publishedAt = DateTime.parse('2026-12-16T10:00:00+06:00');
  final serverTime = DateTime.parse('2026-12-16T12:00:00+06:00');

  Notice makeNotice({
    String id = 'n1',
    NoticeCategory category = NoticeCategory.exams,
    String titleEn = 'Exam Routine',
    String titleBn = 'পরীক্ষার রুটিন',
    String bodyEn = 'Body EN',
    String bodyBn = 'বিবরণ BN',
    DateTime? date,
    bool isRead = false,
    String? link = 'https://school.example.edu/routine.pdf',
  }) => Notice(
    id: id,
    category: category,
    titleEn: titleEn,
    titleBn: titleBn,
    bodyEn: bodyEn,
    bodyBn: bodyBn,
    publishedAt: date ?? publishedAt,
    isRead: isRead,
    link: link,
  );

  group('Notice Equatable', () {
    test('instances with identical properties are equal and share hashCode', () {
      final a = makeNotice();
      final b = makeNotice();

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('instances differing in any field are not equal', () {
      final base = makeNotice();

      expect(base, isNot(equals(makeNotice(id: 'n2'))));
      expect(
        base,
        isNot(equals(makeNotice(category: NoticeCategory.classes))),
      );
      expect(base, isNot(equals(makeNotice(titleEn: 'Other'))));
      expect(base, isNot(equals(makeNotice(titleBn: 'অন্য'))));
      expect(base, isNot(equals(makeNotice(bodyEn: 'Other body'))));
      expect(base, isNot(equals(makeNotice(bodyBn: 'অন্য বিবরণ'))));
      expect(
        base,
        isNot(equals(makeNotice(date: publishedAt.add(const Duration(hours: 1))))),
      );
      expect(base, isNot(equals(makeNotice(isRead: true))));
      expect(base, isNot(equals(makeNotice(link: null))));
    });

    test('copyWith updates isRead and preserves equality when unchanged', () {
      final base = makeNotice();
      expect(base.copyWith(), equals(base));
      expect(base.copyWith(isRead: true), equals(makeNotice(isRead: true)));
    });

    test('fromJson parses fields and helpers localize text', () {
      final parsed = Notice.fromJson({
        'id': 'n1',
        'category': 'exams',
        'title_en': 'Exam Routine',
        'title_bn': 'পরীক্ষার রুটিন',
        'body_en': 'Body EN',
        'body_bn': 'বিবরণ BN',
        'published_at': '2026-12-16T10:00:00+06:00',
        'is_read': false,
        'link': 'https://school.example.edu/routine.pdf',
      });

      expect(parsed, equals(makeNotice()));
      expect(parsed.title('en'), 'Exam Routine');
      expect(parsed.title('bn'), 'পরীক্ষার রুটিন');
      expect(parsed.body('en'), 'Body EN');
      expect(parsed.body('bn'), 'বিবরণ BN');
      expect(parsed.hasLink, isTrue);
      expect(makeNotice(link: null).hasLink, isFalse);
      expect(makeNotice(link: '').hasLink, isFalse);
    });
  });

  group('NoticeFeed Equatable', () {
    test('compares serverTime and notice list by value', () {
      final feedA = NoticeFeed(
        serverTime: serverTime,
        notices: [makeNotice(id: 'n1'), makeNotice(id: 'n2')],
      );
      final feedB = NoticeFeed(
        serverTime: serverTime,
        notices: [makeNotice(id: 'n1'), makeNotice(id: 'n2')],
      );

      expect(feedA, equals(feedB));
      expect(feedA.hashCode, equals(feedB.hashCode));
    });

    test('differs when list order, elements, or serverTime differ', () {
      final n1 = makeNotice(id: 'n1');
      final n2 = makeNotice(id: 'n2');
      final base = NoticeFeed(serverTime: serverTime, notices: [n1, n2]);

      expect(
        base,
        isNot(equals(NoticeFeed(serverTime: serverTime, notices: [n2, n1]))),
      );
      expect(
        base,
        isNot(equals(NoticeFeed(serverTime: serverTime, notices: [n1]))),
      );
      expect(
        base,
        isNot(
          equals(
            NoticeFeed(
              serverTime: serverTime.add(const Duration(minutes: 1)),
              notices: [n1, n2],
            ),
          ),
        ),
      );
    });

    test('copyWith replaces only specified fields', () {
      final n1 = makeNotice(id: 'n1');
      final n2 = makeNotice(id: 'n2');
      final base = NoticeFeed(serverTime: serverTime, notices: [n1]);

      expect(base.copyWith(), equals(base));
      expect(
        base.copyWith(notices: [n1, n2]),
        equals(NoticeFeed(serverTime: serverTime, notices: [n1, n2])),
      );
    });
  });
}
