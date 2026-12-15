
import 'package:flutter/services.dart';

class NativeTools {
  static const channel=MethodChannel('com.durghamrabee.masarefi/tools');
  static Future<bool> exportBackup(String data)=>_bool('exportBackup',data);
  static Future<String?> importBackup()=>channel.invokeMethod<String>('importBackup');
  static Future<bool> setNotifications(bool enabled)=>_bool('notifications',enabled);
  static Future<String?> pickReceipt()=>channel.invokeMethod<String>('pickReceipt');
  static Future<int> reportPageCount(String month,List<List<Object?>> rows)async=>
    (await channel.invokeMethod<int>('reportPageCount',{'month':month,'rows':rows}))!;
  static Future<bool> exportReport(String format,String month,List<List<Object?>> rows)=>_bool('exportReport',{'format':format,'month':month,'rows':rows});
  static Future<String> encryptBackup(String data,String password)async=>
    (await channel.invokeMethod<String>('encryptBackup',{'data':data,'password':password}))!;
  static Future<String> decryptBackup(String data,String password)async=>
    (await channel.invokeMethod<String>('decryptBackup',{'data':data,'password':password}))!;
  static Future<void> updateWidget(String? balance)=>channel.invokeMethod<void>('widget',balance);
  static Future<String> databaseKey({required bool create})async=>
    (await channel.invokeMethod<String>('databaseKey',create))!;
  static Future<String?> consumeQuickAction()=>channel.invokeMethod<String>('consumeQuickAction');
  static Future<String> configureAutoBackup(String data,String password)async=>
    (await channel.invokeMethod<String>('configureAutoBackup',{'data':data,'password':password}))??'لم يُحدد ملف';
  static Future<String> autoBackup(String data)async=>(await channel.invokeMethod<String>('autoBackup',data))??'متوقف';
  static Future<String> disableAutoBackup()async=>(await channel.invokeMethod<String>('disableAutoBackup'))??'متوقف';
  static Future<void> updateDueAlerts(String data)=>channel.invokeMethod<void>('dueAlerts',data);
  static Future<bool> secure()=>_bool('deviceSecure');
  static Future<bool> authenticate()=>_bool('authenticate');
  static Future<bool> screenshotsAllowed()=>_bool('screenshotsAllowed');
  static Future<bool> setScreenshotsAllowed(bool enabled)=>_bool('setScreenshotsAllowed',enabled);
  static Future<bool> lockEnabled()=>_bool('lockEnabled');
  static Future<bool> setLock(bool enabled)=>_bool('setLock',enabled);
  static Future<bool> _bool(String method,[Object? arg])async=>await channel.invokeMethod<bool>(method,arg)??false;
}
