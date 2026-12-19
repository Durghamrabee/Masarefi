import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/ui/dialogs/wallet_name.dart';

void main(){
  Future<void> launch(WidgetTester tester,List<String?> results,{String? name,Set<String> existing=const {}})async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>
      FilledButton(onPressed:()async{
        final result=await showDialog<String>(context:context,
          builder:(_)=>WalletNameDialog(name:name,existingNames:existing));
        results.add(result);
      },child:const Text('فتح'))))));
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();
  }
  final field=find.byKey(const ValueKey('wallet-name-field'));
  testWidgets('add wallet with focused field and complete reverse route animation',(tester)async{
    final results=<String?>[];
    await launch(tester,results);
    await tester.enterText(field,'  محفظة اختبار  ');
    await tester.tap(find.text('حفظ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(tester.takeException(),isNull);
    await tester.pumpAndSettle();
    expect(results,['محفظة اختبار']);
    expect(find.byType(WalletNameDialog),findsNothing);
    expect(tester.takeException(),isNull);
    // Reopen the real dialog after disposing the first route.
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();
    await tester.enterText(field,'محفظة أخرى');
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(results,['محفظة اختبار',null]);
    expect(tester.takeException(),isNull);
  });
  testWidgets('empty and duplicate wallet names do not close the dialog',(tester)async{
    final results=<String?>[];
    await launch(tester,results,existing:{'كاش'});
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب اسم المحفظة'),findsOneWidget);
    expect(results,isEmpty);
    await tester.enterText(field,' كاش ');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('توجد محفظة بهذا الاسم'),findsOneWidget);
    expect(results,isEmpty);
    await tester.enterText(field,'محفظة جديدة');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(results,['محفظة جديدة']);
    expect(tester.takeException(),isNull);
  });
  testWidgets('rename prefilled wallet and dismiss with back without lifecycle error',(tester)async{
    final results=<String?>[];
    await launch(tester,results,name:'نقدي',existing:{'كاش'});
    expect(tester.widget<TextFormField>(field).controller!.text,'نقدي');
    await tester.enterText(field,'اسم معدل');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(results,['اسم معدل']);
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(results,['اسم معدل',null]);
    expect(tester.takeException(),isNull);
  });
}
