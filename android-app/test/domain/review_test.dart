import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/domain/review.dart';
import 'package:masarefi/domain/finance.dart';

void main(){
  Entry entry(int id,int amount,{bool deleted=false})=>Entry(id:id,kind:EntryKind.expense,amount:amount,wallet:1,description:'اختبار',day:'2026-11-03',deleted:deleted);
  test('dashboard order is a permutation',(){
    final order=homeOrder('recent,balance,recent,unknown');
    expect(order.length,homeSections.length);expect(order.toSet(),homeSections.toSet());expect(order.first,'recent');
  });
  test('Arabic search supports digit and hamza normalization',(){
    expect(matchesSearch('إيداع ١٥٠٠٠','ايداع 15000'),true);
    expect(matchesSearch('قهوة اليوم','قهوة غداً'),false);
  });
  test('month review detects changed or deleted transactions',(){
    final original=MonthReview.capture([entry(2,100),entry(1,500)],'2026-11');
    expect(original.expense,600);expect(original.count,2);
    expect(original.same(MonthReview.decode(original.encode())),true);
    expect(original.same(MonthReview.capture([entry(1,500),entry(2,100)],'2026-11')),true);
    expect(original.same(MonthReview.capture([entry(1,500),entry(2,100,deleted:true)],'2026-11')),false);
  });
}
