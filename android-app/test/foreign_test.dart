
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/foreign.dart';

void main(){
  test('currency quantity separate from revaluation',(){
    final w=ForeignWallet('USD',1500,[]).move(1234,'2026-01-01','opening');
    expect(w.balance,1234);
    expect(w.value,18510);
    expect(w.withRate(1600).value,19744);
    expect(w.withRate(1600).moves.single.rate,1500);
    expect(()=>w.move(-1235,'2026-01-01','overspend'),throwsStateError);
    expect(parseMinor('١٢٫٣٤'),1234);
    expect(ForeignBook.decode(ForeignBook([w]).encode()).wallets.single.balance,1234);
  });
  test('V5 cutover validates balances and excludes fictional income',(){
    final snapshot={'format':'masarefi-v5-cutover','version':1,'day':'2026-01-01',
      'balances':{'كاش':100,'كي كارد':-20,'زين كاش':0,'دولار':2.5},'total':3830,'fx':1500,
      'commitments':[],'reserve':20,'goal':100,'percent':[50,20,20,10],'undated':true};
    final backup=jsonDecode(migrateV5Snapshot(jsonEncode(snapshot)));
    expect(backup['entries'].length,2);
    expect(backup['entries'][0]['purpose'],'opening');
    expect(backup['entries'][1]['purpose'],'adjustment');
    expect(()=>migrateV5Snapshot(jsonEncode({...snapshot,'total':3831})),throwsFormatException);
  });
}
