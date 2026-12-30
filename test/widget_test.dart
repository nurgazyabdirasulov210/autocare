import 'package:autocare/core/app_strings.dart';
import 'package:autocare/core/widgets.dart';
import 'package:autocare/features/jobs/jobs.dart';
import 'package:autocare/features/jobs/receipt_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('StatusBadge shows job status title', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusBadge(JobStatus.waitingApproval)),
      ),
    );
    expect(find.text(JobStatus.waitingApproval.title), findsOneWidget);
  });

  testWidgets('ReceiptScreen renders items, payment method, and total',
      (tester) async {
    final job = Job(
      id: 'job_1001',
      number: 'AC-1001',
      ownerId: 'u1',
      car: 'Toyota Camry · 01 KG 777 ABC',
      service: 'Плановое ТО',
      date: DateTime(2026, 12, 29, 10, 0),
      master: 'Азамат',
      status: JobStatus.completed,
      paymentMethod: PaymentMethod.card,
      mileageAtService: 64200,
      items: const [
        EstimateItem('Замена масла', 1200, true, false, 1.0),
        EstimateItem('Фильтр', 650, true, true, 0, 'F-1', 1, false),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: ReceiptScreen(job: job)),
    );
    expect(find.text('AC-1001'), findsOneWidget);
    expect(find.text('1 850 сом'), findsOneWidget);
    expect(find.text(PaymentMethod.card.title), findsOneWidget);
    await tester.scrollUntilVisible(find.text(AppStrings.share), 120);
    expect(find.text(AppStrings.share), findsOneWidget);
  });
}
