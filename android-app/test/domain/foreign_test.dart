import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/domain/foreign.dart';

void main(){
  test('FX purchase/sale preserves signed values and treats fee separately',(){
    final buy=ExchangeInput('USD',1,1000,1500,100,true);
    expect(buy.dinars,15000);expect(buy.iqdDelta,-15100);expect(buy.foreignDelta,1000);
    final sell=ExchangeInput('USD',1,1000,1500,100,false);
    expect(sell.iqdDelta,14900);expect(sell.foreignDelta,-1000);
    expect(()=>exchangeValue(0,1500),throwsArgumentError);
  });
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
}
