import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slashjob/app/theme/app_theme.dart';
import 'package:slashjob/core/utils/date_utils.dart';
import 'package:slashjob/features/admin/data/admin_repository.dart';
import 'package:slashjob/features/auth/data/user_model.dart';
import 'package:slashjob/features/auth/presentation/developer_screen.dart';
import 'package:slashjob/features/auth/presentation/login_screen.dart';
import 'package:slashjob/features/jobs/data/job_post_model.dart';

void main() {
  group('Domain models & backward compatibility', () {
    test('AppUser.fromMap handles legacy GovIDurl and DiplomaMarkSheeturl keys',
        () {
      final user = AppUser.fromMap('u1', {
        'name': 'Asha Patel',
        'email': 'asha@example.com',
        'User': 'Employ',
        'Reg': 'YES',
        'REGID': 42,
        'Education detail': '12th passed',
        'GovIDurl': 'https://example.com/gov.pdf',
        'DiplomaMarkSheeturl': 'https://example.com/diploma.pdf',
      });

      expect(user.isEmployee, isTrue);
      expect(user.isAdmin, isFalse);
      expect(user.isRegistered, isTrue);
      expect(user.regId, 42);
      expect(user.govIDUrl, 'https://example.com/gov.pdf');
      expect(user.diplomaMarkSheetUrl, 'https://example.com/diploma.pdf');
      expect(user.documents.where((d) => d.isAvailable).length, 2);
    });

    test('JobPost.fromMap and ApplicationStatus parse safely', () {
      final future = DateTime.now().add(const Duration(days: 3));
      final post = JobPost.fromMap('p1', {
        'companyName': 'Acme Tech',
        'companyDescription': 'Hiring junior technicians',
        'companyImage': 'https://example.com/banner.jpg',
        'postID': 7,
        'postExpiredData': future.toIso8601String(),
      });

      expect(post.companyName, 'Acme Tech');
      expect(post.postId, 7);
      expect(post.isExpired, isFalse);

      expect(ApplicationStatus.fromString('approved'), ApplicationStatus.approved);
      expect(ApplicationStatus.fromString('rejected'), ApplicationStatus.rejected);
      expect(ApplicationStatus.fromString(null), ApplicationStatus.pending);
    });

    test('AdminRepository.buildExcelBytes generates a valid .xlsx workbook', () {
      const candidate = AppUser(
        uid: 'u1',
        name: 'Ravi Kumar',
        email: 'ravi@example.com',
        role: 'Employ',
        isRegistered: true,
        regId: 101,
        phoneNo: '9876543210',
        educationDetail: 'ITI',
      );

      final bytes = AdminRepository.buildExcelBytes([candidate]);
      expect(bytes, isNotEmpty);

      final decoded = Excel.decodeBytes(bytes);
      final sheet = decoded.sheets['UserDetails'];
      expect(sheet, isNotNull);
      expect(sheet!.maxRows, 2);
      expect(sheet.rows[0].first?.value.toString(), 'REGID');
      expect(sheet.rows[1][1]?.value.toString(), 'Ravi Kumar');
    });

    test('formatExpiryCountdown handles expired and active dates', () {
      expect(
        formatExpiryCountdown(DateTime.now().subtract(const Duration(hours: 1))),
        'Expired',
      );
      expect(
        formatExpiryCountdown(DateTime.now().add(const Duration(days: 2, hours: 3))),
        '2d left',
      );
    });
  });

  group('Modernized Material 3 screens', () {
    testWidgets('LoginScreen validates empty form submission', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.text('Welcome to Slas Job'), findsOneWidget);
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('DeveloperScreen displays developer profile card', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const DeveloperScreen(),
        ),
      );

      expect(find.text('Patel Jaimin Dharmeshbhai'), findsOneWidget);
      expect(find.text('Connect on LinkedIn'), findsOneWidget);
    });
  });
}
