
package com.durghamrabee.masarefi

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.AtomicFile
import java.io.File
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

object AutoBackup {
    private fun prefs(c:Context)=c.getSharedPreferences("masarefi_auto_backup",Context.MODE_PRIVATE)
    private fun hash(text:String)=MessageDigest.getInstance("SHA-256").digest(text.toByteArray(Charsets.UTF_8)).joinToString(""){"%02x".format(it)}
    private fun stamp():String=SimpleDateFormat("yyyy-MM-dd HH:mm",Locale.ROOT).apply{timeZone=TimeZone.getTimeZone("Asia/Baghdad")}.format(Date())
    private fun local(c:Context,text:String){
        val file=AtomicFile(File(c.filesDir,"last-auto-encrypted.json"))
        val out=file.startWrite()
        try{out.write(text.toByteArray(Charsets.UTF_8));file.finishWrite(out)}
        catch(e:Exception){file.failWrite(out);throw e}
    }
    private fun write(c:Context,uri:Uri,text:String){
        val out=c.contentResolver.openOutputStream(uri,"wt")?:error("Unable to write")
        out.use{it.write(text.toByteArray(Charsets.UTF_8))}
    }
    @Synchronized fun configure(c:Context,uri:Uri,flags:Int,data:String,password:String):String{
        require((flags and Intent.FLAG_GRANT_WRITE_URI_PERMISSION) != 0)
        c.contentResolver.takePersistableUriPermission(uri,flags)
        val cipher=BackupCrypto.encrypt(data,password)
        local(c,cipher)
        write(c,uri,cipher)
        val old=prefs(c).getString("uri",null)
        val status="تم حفظ نسخة مشفرة: "+stamp()
        check(prefs(c).edit().putString("uri",uri.toString()).putString("password",DeviceSecrets.seal(password))
            .putString("hash",hash(data)).putString("status",status).commit())
        if(old!=null && old!=uri.toString())release(c,Uri.parse(old))
        return status
    }
    @Synchronized fun update(c:Context,data:String):String{
        val p=prefs(c)
        val uri=p.getString("uri",null)?:return "النسخ التلقائي متوقف"
        return try{
            val digest=hash(data)
            if(p.getString("hash",null)==digest)return p.getString("status","النسخة محدثة")!!
            val password=DeviceSecrets.unseal(p.getString("password",null)?:error("Missing key"))
            val cipher=BackupCrypto.encrypt(data,password)
            local(c,cipher)
            write(c,Uri.parse(uri),cipher)
            val status="تم حفظ نسخة مشفرة: "+stamp()
            check(p.edit().putString("hash",digest).putString("status",status).commit())
            status
        }catch(e:Exception){
            "تعذر تحديث الملف الخارجي؛ أعد اختيار مكان النسخ أو صدّر نسخة يدوياً"
        }
    }
    private fun release(c:Context,uri:Uri){
        try {
            val permission=c.contentResolver.persistedUriPermissions.find{it.uri==uri}?:return
            val flags=(if(permission.isReadPermission)Intent.FLAG_GRANT_READ_URI_PERMISSION else 0) or
                (if(permission.isWritePermission)Intent.FLAG_GRANT_WRITE_URI_PERMISSION else 0)
            if(flags!=0)c.contentResolver.releasePersistableUriPermission(uri,flags)
        }catch(_:Exception){}
    }
    @Synchronized fun disable(c:Context){
        val uri=prefs(c).getString("uri",null)
        prefs(c).edit().clear().commit()
        if(uri!=null)release(c,Uri.parse(uri))
    }
}
