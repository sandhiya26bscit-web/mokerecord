import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/payment_schedule.dart';
import 'package:rainwater_calculator/screens/payment_calendar_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/payment_storage.dart';

void main() {
  final today = DateTime(2026, 12, 15);

  group('PaymentEntry', () {
    test('classifies overdue, dueSoon, upcoming, and paid accurately', () {
      final overdue = PaymentEntry(
        id: 'p1',
        title: 'Water Bill',
        category: PaymentCategory.utilities,
        amount: 600,
        dueDate: DateTime(2026, 12, 10),
        reminderDaysBefore: 3,
      );
      final dueToday = overdue.copyWith(
        id: 'p2',
        dueDate: DateTime(2026, 12, 15),
      );
      final dueSoon = overdue.copyWith(
        id: 'p3',
        dueDate: DateTime(2026, 12, 17),
      );
      final upcoming = overdue.copyWith(
        id: 'p4',
        dueDate: DateTime(2026, 12, 25),
      );
      final paid = overdue.copyWith(
        id: 'p5',
        isPaid: true,
        paidAt: DateTime(2026, 12, 10),
      );

      expect(overdue.status(from: today), PaymentStatus.overdue);
      expect(overdue.needsReminder(from: today), isTrue);
      expect(overdue.reminderLabel(from: today), 'Overdue by 5 days');

      expect(dueToday.status(from: today), PaymentStatus.dueSoon);
      expect(dueToday.reminderLabel(from: today), 'Due today');

      expect(dueSoon.status(from: today), PaymentStatus.dueSoon);
      expect(dueSoon.reminderLabel(from: today), 'Due in 2 days');

      expect(upcoming.status(from: today), PaymentStatus.upcoming);
      expect(upcoming.needsReminder(from: today), isFalse);
      expect(upcoming.reminderLabel(from: today), 'Due 2026-12-25');

      expect(paid.status(from: today), PaymentStatus.paid);
      expect(paid.needsReminder(from: today), isFalse);
      expect(paid.reminderLabel(from: today), 'Paid on 2026-12-10');
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        PaymentEntry(
          id: 'p10',
          title: 'Monthly Rent',
          category: PaymentCategory.rent,
          amount: 18000,
          dueDate: DateTime(2026, 12, 5),
          reminderDaysBefore: 5,
          isPaid: true,
          paidAt: DateTime(2026, 12, 4),
          notes: 'Paid via NEFT',
        ),
      ];

      final raw = PaymentEntry.encodeList(items);
      final decoded = PaymentEntry.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.title, 'Monthly Rent');
      expect(decoded.first.category, PaymentCategory.rent);
      expect(decoded.first.reminderDaysBefore, 5);
      expect(decoded.first.isPaid, isTrue);
      expect(decoded.first.notes, 'Paid via NEFT');
    });
  });

  group('PaymentStorage', () {
    test('saves and loads payments from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = PaymentStorage();

      await storage.savePayments([
        PaymentEntry(
          id: 's1',
          title: 'Fiber Internet',
          category: PaymentCategory.internet,
          amount: 999,
          dueDate: DateTime(2026, 12, 20),
        ),
      ]);

      final loaded = await storage.loadPayments();
      expect(loaded, hasLength(1));
      expect(loaded.first.title, 'Fiber Internet');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        PaymentStorage.storageKey: '{corrupt',
      });
      const storage = PaymentStorage();

      expect(await storage.loadPayments(), isEmpty);
    });
  });

  group('PaymentCalendarScreen', () {
    testWidgets(
      'shows due-date reminders banner, calendar day selection, and month switch',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          PaymentStorage.storageKey: PaymentEntry.encodeList([
            PaymentEntry(
              id: 'ov1',
              title: 'Maintenance Due',
              category: PaymentCategory.maintenance,
              amount: 1500,
              dueDate: DateTime(2026, 12, 10),
            ),
            PaymentEntry(
              id: 'soon1',
              title: 'Internet Bill',
              category: PaymentCategory.internet,
              amount: 800,
              dueDate: DateTime(2026, 12, 17),
            ),
            PaymentEntry(
              id: 'jan1',
              title: 'January Rent',
              category: PaymentCategory.rent,
              amount: 16000,
              dueDate: DateTime(2027, 1, 5),
            ),
          ]),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: PaymentCalendarScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('payment_reminders_banner')), findsOneWidget);
        expect(find.text('2 due-date reminders'), findsOneWidget);
        expect(find.text('1 overdue · 1 due soon'), findsOneWidget);
        expect(find.text('December 2026'), findsOneWidget);

        // Tap calendar day 2026-12-17 -> filters to Internet Bill
        await tester.ensureVisible(
          find.byKey(const Key('calendar_day_2026-12-17')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar_day_2026-12-17')));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text('Payments on 2026-12-17'), findsOneWidget);
        expect(find.text('Internet Bill'), findsOneWidget);
        expect(find.text('Maintenance Due'), findsNothing);

        // Clear selected date -> full month
        await tester.tap(find.byKey(const Key('clear_selected_date_button')));
        await tester.pumpAndSettle();
        expect(find.text('Maintenance Due'), findsOneWidget);

        // Switch to January 2027 -> shows January Rent
        await tester.ensureVisible(
          find.byKey(const Key('calendar_next_month')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar_next_month')));
        await tester.pumpAndSettle();
        expect(find.text('January 2027'), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();
        expect(find.text('January Rent'), findsOneWidget);
      },
    );

    testWidgets(
      'schedules payment, marks paid, reopens, and deletes with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: PaymentCalendarScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();
        expect(
          find.text('No scheduled payments for December'),
          findsOneWidget,
        );

        // Schedule payment for today (2026-12-15 -> Due today reminder)
        await tester.tap(find.byKey(const Key('add_payment_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('payment_title_field')),
          'December Rent',
        );
        await tester.enterText(
          find.byKey(const Key('payment_amount_field')),
          '15000',
        );
        await tester.tap(find.byKey(const Key('save_payment_button')));
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, 400));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('payment_reminders_banner')), findsOneWidget);
        expect(find.text('1 due-date reminder'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, -450));
        await tester.pumpAndSettle();
        expect(find.text('December Rent'), findsOneWidget);
        expect(find.text('Due today'), findsOneWidget);

        const storage = PaymentStorage();
        var saved = await storage.loadPayments();
        expect(saved, hasLength(1));
        final id = saved.first.id;

        // Mark paid -> clears reminder banner
        await tester.ensureVisible(
          find.byKey(Key('toggle_paid_payment_$id')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('toggle_paid_payment_$id')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('payment_reminders_banner')), findsNothing);
        saved = await storage.loadPayments();
        expect(saved.first.isPaid, isTrue);

        // Reopen -> reminder banner returns
        await tester.drag(find.byType(ListView), const Offset(0, -150));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('toggle_paid_payment_$id')));
        await tester.pumpAndSettle();
        saved = await storage.loadPayments();
        expect(saved.first.isPaid, isFalse);

        await tester.scrollUntilVisible(
          find.byKey(const Key('payment_reminders_banner')),
          -300,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('payment_reminders_banner')), findsOneWidget);

        // Delete payment
        await tester.scrollUntilVisible(
          find.byKey(Key('delete_payment_$id')),
          300,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.drag(find.byType(ListView), const Offset(0, -150));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('delete_payment_$id')));
        await tester.pumpAndSettle();
        expect(await storage.loadPayments(), isEmpty);
      },
    );

    testWidgets('opens from dashboard and rent calculator', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.drag(
        find.descendant(
          of: find.byType(RainWaterApp),
          matching: find.byType(ListView),
        ).first,
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_payments_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Payment Calendar'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('payments_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Payment Calendar'), findsOneWidget);
    });
  });
}
