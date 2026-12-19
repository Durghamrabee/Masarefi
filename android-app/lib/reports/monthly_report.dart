import 'package:masarefi/domain/finance.dart';

/// Shared wire format for the PDF and XLSX writers in native/.
/// Keep the eight columns, Arabic labels and two trailing totals in sync
/// with FinancialPdf.kt and ReportWriter.kt.
List<List<Object?>> monthlyReportRows(
  List<Entry> entries,
  Map<int, String> wallets,
  String month,
) {
  return <List<Object?>>[
    ['التاريخ', 'الوصف', 'التصنيف', 'المحفظة', 'إلى محفظة', 'نوع الحركة', 'المبلغ بالدينار', 'العمولة بالدينار'],
    for (final e in entries.where((e) => !e.deleted && e.day.startsWith(month)))
      [
        e.day,
        e.description,
        categoryOf(e),
        wallets[e.wallet] ?? '',
        wallets[e.destination] ?? '',
        switch (e.purpose) {
          'normal' => kindLabel(e.kind),
          'opening' => 'رصيد افتتاحي',
          _ => 'تسوية',
        },
        e.amount,
        e.fee,
      ],
    ['إجمالي الدخل', '', '', '', '', '', totalFor(entries, EntryKind.income, month), 0],
    ['إجمالي الصرف', '', '', '', '', '', totalFor(entries, EntryKind.expense, month), 0],
  ];
}
