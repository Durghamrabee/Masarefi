enum EntryKind { income, expense, transfer }

String kindLabel(EntryKind k) => switch(k) {
  EntryKind.income => 'إيداع', EntryKind.expense => 'صرف', EntryKind.transfer => 'تحويل'
};

class Entry {
  final int? id;
  final EntryKind kind;
  final int amount, wallet;
  final int? destination;
  final String description, day;
  final bool deleted;
  final String category, purpose;
  final int fee;
  Entry({this.id, required this.kind, required this.amount,
    required this.wallet, this.destination, required this.description,
    required this.day, this.deleted = false, this.category='', this.purpose='normal', this.fee=0}) {
    if(!['normal','opening','adjustment'].contains(purpose) || fee<0 || fee>1000000000000 ||
      (kind!=EntryKind.transfer && fee!=0) || (kind==EntryKind.transfer && purpose!='normal') ||
      (purpose=='opening' && kind!=EntryKind.income)) throw ArgumentError('Invalid entry type');
    if (amount <= 0 || amount > 1000000000000) {
      throw ArgumentError('Invalid amount');
    }
    if (wallet <= 0 || (kind == EntryKind.transfer
        ? destination == null || destination! <= 0 || destination == wallet
        : destination != null)) {
      throw ArgumentError('Invalid wallets');
    }
    if (description.trim().isEmpty || !validDay(day)) {
      throw ArgumentError('Invalid entry');
    }
  }
  Map<String, Object?> toMap() => {
    if (id != null) 'id': id, 'kind': kind.name, 'amount': amount,
    'wallet': wallet, 'destination': destination, 'description': description,
    'day': day, 'deleted': deleted ? 1 : 0, 'category':category,'purpose':purpose,'fee':fee,
  };
  factory Entry.fromMap(Map<String, Object?> m) => Entry(
    id: m['id'] as int, kind: EntryKind.values.byName(m['kind'] as String),
    amount: m['amount'] as int, wallet: m['wallet'] as int,
    destination: m['destination'] as int?, description: m['description'] as String,
    day: m['day'] as String, deleted: m['deleted'] == 1,
    category: m['category'] as String? ?? '',purpose:m['purpose'] as String? ?? 'normal',fee:m['fee'] as int? ?? 0,
  );
}

String dateKey(DateTime d) => d.toIso8601String().substring(0, 10);
String baghdadToday() => dateKey(DateTime.now().toUtc().add(const Duration(hours: 3)));
bool validDay(String s) {
  final parsed = DateTime.tryParse(s);
  return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) &&
      parsed != null && dateKey(parsed) == s;
}

int? parseAmount(String raw) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  var s = raw.trim();
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
  }
  s = s.replaceAll('٬', ',');
  if (!RegExp(r'^(\d+|\d{1,3}(,\d{3})+)$').hasMatch(s)) return null;
  final n = int.tryParse(s.replaceAll(',', ''));
  return n != null && n > 0 && n <= 1000000000000 ? n : null;
}

String money(int n) => '${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} د.ع';

Map<int, int> balances(Iterable<Entry> entries, Iterable<int> wallets) {
  final result = {for (final id in wallets) id: 0};
  for (final e in entries.where((e) => !e.deleted)) {
    result[e.wallet] = (result[e.wallet] ?? 0) +
        (e.kind == EntryKind.income ? e.amount : -e.amount-e.fee);
    if (e.kind == EntryKind.transfer) {
      final target = e.destination!;
      result[target] = (result[target] ?? 0) + e.amount;
    }
  }
  return result;
}

int spending(Entry e)=>e.deleted || e.purpose!='normal'?0:
  e.kind==EntryKind.expense?e.amount:e.kind==EntryKind.transfer?e.fee:0;
int totalFor(Iterable<Entry> entries, EntryKind kind, String month) =>
  entries.where((e) => !e.deleted && e.purpose=='normal' && e.day.startsWith(month))
    .fold<int>(0,(sum,e)=>sum+(kind==EntryKind.expense?spending(e):e.kind==kind?e.amount:0));

String categoryOf(Entry e)=>e.kind==EntryKind.transfer?'عمولات التحويل':e.category.trim().isEmpty?e.description.trim():e.category.trim();

Map<String,int> spendingByCategory(Iterable<Entry> entries,String month){
  final result=<String,int>{};
  for(final e in entries.where((e)=>e.day.startsWith(month))){
    final n=spending(e);
    if(n>0)result.update(categoryOf(e),(v)=>v+n,ifAbsent:()=>n);
  }
  return result;
}
