import 'dart:convert';

import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/domain/foreign.dart';
import 'package:masarefi/domain/planning.dart';

// A cutover snapshot intentionally does not create fictional historical payments.
String migrateV5Snapshot(String raw){
  final m=jsonDecode(raw) as Map;
  if(m['format']!='masarefi-v5-cutover'||m['version']!=1)throw const FormatException('Invalid V5 snapshot');
  final day=m['day'] as String;
  if(!validDay(day)||day.compareTo(baghdadToday())>0)throw const FormatException('Invalid snapshot date');
  final balances=Map<String,dynamic>.from(m['balances'] as Map);
  if(balances.keys.toSet().difference({'كاش','كي كارد','زين كاش','دولار'}).isNotEmpty || balances.length!=4)throw const FormatException('Unexpected wallets');
  final wallets=<Map<String,Object?>>[],entries=<Map<String,Object?>>[],commitments=<Map<String,Object?>>[];
  var id=0,entryId=0,commitId=0,iqd=0;
  for(final name in ['كاش','كي كارد','زين كاش']){
    final n=balances[name];
    if(n is! int||n.abs()>1000000000000)throw const FormatException('Invalid IQD balance');
    wallets.add({'id':++id,'name':name});iqd+=n;
    if(n!=0){
      entries.add(Entry(id:++entryId,kind:n>0?EntryKind.income:EntryKind.expense,amount:n.abs(),wallet:id,
        description:'رصيد مرحّل من البوت',day:day,purpose:n>0?'opening':'adjustment').toMap());
    }
  }
  final usd=balances['دولار'];
  final rate=m['fx'] as int;
  if(usd is! num||!usd.isFinite||usd.abs()>999999999.99||rate<0||rate>1000000)throw const FormatException('Invalid USD balance');
  final cents=(usd*100).round();
  if((usd*100-cents).abs()>0.0001)throw const FormatException('Invalid USD precision');
  final foreign=ForeignWallet('USD',rate,cents==0?[]:[ForeignMove(day,'رصيد مرحّل من البوت',cents,rate)]);
  // Apps Script Math.round rounds negative halves towards positive infinity.
  final oldValue=(cents*rate/100+0.5).floor();
  if(iqd+oldValue!=m['total'] || (cents!=0&&rate==0) || foreign.value!=oldValue)throw const FormatException('Balances do not reconcile');
  for(final row in m['commitments'] as List){
    final c=Commitment(kind:CommitmentKind.values.byName(row['kind'] as String),name:row['name'] as String,amount:row['amount'] as int,
      due:row['due'] as String?,repeat:Repeat.values.byName(row['repeat'] as String));
    commitments.add({'id':++commitId,...c.toMap()});
  }
  final reserve=m['reserve'] as int,goal=m['goal'] as int;
  if(reserve<0||goal<0||reserve>1000000000000||goal>1000000000000)throw const FormatException('Invalid savings');
  final percent=(m['percent'] as List).cast<int>();
  allocateIncome(0,percent);
  final settings=<Map<String,Object?>>[
    {'key':'reserve','value':'$reserve'},{'key':'goal','value':'$goal'},
    {'key':'allocation','value':percent.join(',')},{'key':'undated','value':m['undated']==true?'on':'off'},
    {'key':'fxBook','value':ForeignBook([foreign]).encode()},
    {'key':'cutoverDay','value':day},
  ];
  return jsonEncode({'format':'masarefi-backup','version':3,'wallets':wallets,'entries':entries,'commitments':commitments,'payments':[],'settings':settings});
}
