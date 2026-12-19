import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/reports/monthly_report.dart';

void main() {
  const month = '2026-12';
  const wallets = {1: 'كاش', 2: 'كي كارد'};

  test('empty month still has the native header and both totals', () {
    final rows = monthlyReportRows([], wallets, month);
    expect(rows, hasLength(3));
    expect(rows.first, [
      'التاريخ', 'الوصف', 'التصنيف', 'المحفظة', 'إلى محفظة',
      'نوع الحركة', 'المبلغ بالدينار', 'العمولة بالدينار',
    ]);
    expect(rows[1].first, 'إجمالي الدخل');
    expect(rows[2].first, 'إجمالي الصرف');
    expect(rows[1][6], 0);
    expect(rows[2][6], 0);
  });

  test('native export reconciles with categories and excludes deleted and older entries', () {
    Entry row(EntryKind kind, int amount, {
      String purpose = 'normal',
      String category = '',
      String day = '2026-12-01',
      bool deleted = false,
      int fee = 0,
    }) => Entry(
      wallet: 1,
      destination: kind == EntryKind.transfer ? 2 : null,
      kind: kind,
      description: 'اختبار',
      day: day,
      deleted: deleted,
      amount: amount,
      fee: fee,
      category: category,
      purpose: purpose,
    );

    final entries = [
      row(EntryKind.income, 50000, purpose: 'opening'),
      row(EntryKind.income, 20000),
      row(EntryKind.expense, 5000, category: '  نقل  '),
      row(EntryKind.transfer, 10000, fee: 250),
      row(EntryKind.expense, 500, purpose: 'adjustment'),
      row(EntryKind.expense, 7000, deleted: true),
      row(EntryKind.income, 9000, day: '2026-11-30'),
    ];
    final rows = monthlyReportRows(entries, wallets, month);
    expect(rows, hasLength(8));
    expect(rows.every((row) => row.length == 8), isTrue);
    expect(rows[1][5], 'رصيد افتتاحي');
    expect(rows[3][2], 'نقل');
    expect(rows[4].sublist(2), ['عمولات التحويل', 'كاش', 'كي كارد', 'تحويل', 10000, 250]);
    expect(rows[5][5], 'تسوية');
    expect(rows[6][6], 20000);
    expect(rows[7][6], 5250);
    final categories = spendingByCategory(entries, month);
    expect(categories, {'نقل': 5000, 'عمولات التحويل': 250});
    expect(categories.values.reduce((a, b) => a + b), rows.last[6]);
  });
}
