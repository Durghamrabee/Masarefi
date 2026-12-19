import 'dart:convert';
import 'finance.dart';

const currencyNames={'USD':'دولار أمريكي','EUR':'يورو','GBP':'جنيه إسترليني','SAR':'ريال سعودي','AED':'درهم إماراتي','TRY':'ليرة تركية'};
int? parseMinor(String input){
  var s=input.trim();
  const ar='٠١٢٣٤٥٦٧٨٩',fa='۰۱۲۳۴۵۶۷۸۹';
  for(var i=0;i<10;i++){s=s.replaceAll(ar[i],'$i').replaceAll(fa[i],'$i');}
  s=s.replaceAll('٫','.');
  if(!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(s))return null;
  final parts=s.split('.');
  final n=int.parse(parts.first)*100+(parts.length==2?int.parse(parts.last.padRight(2,'0')):0);
  return n>0?n:null;
}
String minorText(int n)=>'${n<0?'-':''}${n.abs()~/100}.${(n.abs()%100).toString().padLeft(2,'0')}';
class ForeignMove{
  final String day,note;
  final int minor,rate;
  ForeignMove(this.day,this.note,this.minor,this.rate){
    if(!validDay(day)||note.trim().isEmpty||minor==0||minor.abs()>99999999999||rate<0||rate>1000000)throw ArgumentError('Invalid foreign movement');
  }
  factory ForeignMove.fromMap(Map m)=>ForeignMove(m['day'] as String,m['note'] as String,m['minor'] as int,m['rate'] as int);
  Map<String,Object?> toMap()=>{'day':day,'note':note,'minor':minor,'rate':rate};
}
class ForeignWallet{
  final String code;
  final int rate;
  final List<ForeignMove> moves;
  ForeignWallet(this.code,this.rate,List<ForeignMove> moves):moves=List.unmodifiable(moves){
    if(!currencyNames.containsKey(code)||rate<0||rate>1000000||balance.abs()>99999999999)throw ArgumentError('Invalid foreign wallet');
  }
  int get balance=>moves.fold<int>(0,(s,m)=>s+m.minor);
  int get value=>balance<0?-((-balance*rate+50)~/100):(balance*rate+50)~/100;
  ForeignWallet withRate(int n)=>ForeignWallet(code,n,moves);
  ForeignWallet move(int n,String day,String note){
    if(n<0&&balance+n<0)throw StateError('Insufficient foreign balance');
    return ForeignWallet(code,rate,[...moves,ForeignMove(day,note,n,rate)]);
  }
  factory ForeignWallet.fromMap(Map m)=>ForeignWallet(m['code'] as String,m['rate'] as int,(m['moves'] as List).map((x)=>ForeignMove.fromMap(x as Map)).toList());
  Map<String,Object?> toMap()=>{'code':code,'rate':rate,'moves':moves.map((m)=>m.toMap()).toList()};
}
class ForeignBook{
  final List<ForeignWallet> wallets;
  ForeignBook(List<ForeignWallet> wallets):wallets=List.unmodifiable(wallets){
    if(wallets.map((w)=>w.code).toSet().length!=wallets.length)throw ArgumentError('Duplicate currency');
  }
  int get value=>wallets.fold<int>(0,(n,w)=>n+w.value);
  ForeignBook withWallet(ForeignWallet w)=>ForeignBook([...wallets.where((x)=>x.code!=w.code),w]);
  String encode()=>jsonEncode(wallets.map((w)=>w.toMap()).toList());
  factory ForeignBook.decode(String? raw)=>ForeignBook(raw==null?[]:(jsonDecode(raw) as List).map((m)=>ForeignWallet.fromMap(m as Map)).toList());
}

int exchangeValue(int minor,int rate){
  if(minor<=0||minor>99999999999||rate<=0||rate>1000000)throw ArgumentError('Invalid exchange');
  final value=(minor*rate+50)~/100;
  if(value<1||value>1000000000000)throw ArgumentError('Invalid IQD value');
  return value;
}
class ExchangeInput{
  final String code;
  final int wallet,minor,rate,fee;
  final bool buy;
  ExchangeInput(this.code,this.wallet,this.minor,this.rate,this.fee,this.buy){
    if(!currencyNames.containsKey(code)||wallet<=0||fee<0||fee>1000000000000)throw ArgumentError('Invalid exchange');
    exchangeValue(minor,rate);
  }
  int get dinars=>exchangeValue(minor,rate);
  int get iqdDelta=>buy?-dinars-fee:dinars-fee;
  int get foreignDelta=>buy?minor:-minor;
}
