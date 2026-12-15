
package com.durghamrabee.masarefi

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

object DeviceSecrets {
    private const val ALIAS = "masarefi.local.wrap.v1"
    private fun key(create:Boolean):SecretKey {
        val store=KeyStore.getInstance("AndroidKeyStore").apply{load(null)}
        val existing=store.getKey(ALIAS,null) as? SecretKey
        if(existing!=null)return existing
        check(create)
        val gen=KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore")
        gen.init(KeyGenParameterSpec.Builder(ALIAS,KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256).build())
        return gen.generateKey()
    }
    fun seal(text:String):String {
        val cipher=Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE,key(true))
        return Base64.encodeToString(cipher.iv+cipher.doFinal(text.toByteArray(Charsets.UTF_8)),Base64.NO_WRAP)
    }
    fun unseal(text:String):String {
        val raw=Base64.decode(text,Base64.NO_WRAP)
        require(raw.size>=28)
        val cipher=Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE,key(false),GCMParameterSpec(128,raw.copyOfRange(0,12)))
        return cipher.doFinal(raw.copyOfRange(12,raw.size)).toString(Charsets.UTF_8)
    }
    @Synchronized fun databaseKey(context:Context,create:Boolean):String {
        val prefs=context.getSharedPreferences("masarefi_keys",Context.MODE_PRIVATE)
        val existing=prefs.getString("database",null)
        if(existing!=null)return unseal(existing)
        check(create)
        val bytes=ByteArray(32).also(SecureRandom()::nextBytes)
        val password=Base64.encodeToString(bytes,Base64.NO_WRAP)
        bytes.fill(0)
        check(prefs.edit().putString("database",seal(password)).commit())
        return password
    }
}
