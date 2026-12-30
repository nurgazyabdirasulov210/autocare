import 'package:autocare/core/enums/job_status.dart';
import 'package:autocare/features/jobs/upcoming_job_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('длинный статус переносится на узком экране', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 260,
            child: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child:
                  const UpcomingJobHeading(status: JobStatus.waitingApproval),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Ближайшая запись'), findsOneWidget);
    expect(find.text(JobStatus.waitingApproval.title), findsOneWidget);
  });
}
