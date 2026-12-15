
package com.durghamrabee.masarefi

import android.util.Base64
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

object BackupCrypto {
    private const val PREFIX = "MASAREFI-ENC-1:"
    private const val ITERATIONS = 600_000
    private val random = SecureRandom()
    private fun derive(password: String, salt: ByteArray): SecretKeySpec {
        require(password.length in 12..256)
        val spec = PBEKeySpec(password.toCharArray(), salt, ITERATIONS, 256)
        return try {
            val bytes = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
            try { SecretKeySpec(bytes, "AES") } finally { bytes.fill(0) }
        } finally { spec.clearPassword() }
    }
    fun encrypt(data: String, password: String): String {
        val bytes = data.toByteArray(Charsets.UTF_8)
        require(bytes.size <= 14_000_000)
        val salt = ByteArray(16).also(random::nextBytes)
        val iv = ByteArray(12).also(random::nextBytes)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, derive(password, salt), GCMParameterSpec(128, iv))
        cipher.updateAAD(PREFIX.toByteArray(Charsets.UTF_8))
        return PREFIX + Base64.encodeToString(salt + iv + cipher.doFinal(bytes), Base64.NO_WRAP)
    }
    fun decrypt(data: String, password: String): String {
        require(data.startsWith(PREFIX) && data.length <= 20_000_000)
        val bytes = Base64.decode(data.removePrefix(PREFIX), Base64.NO_WRAP)
        require(bytes.size >= 44)
        val salt = bytes.copyOfRange(0, 16)
        val iv = bytes.copyOfRange(16, 28)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, derive(password, salt), GCMParameterSpec(128, iv))
        cipher.updateAAD(PREFIX.toByteArray(Charsets.UTF_8))
        return cipher.doFinal(bytes.copyOfRange(28, bytes.size)).toString(Charsets.UTF_8)
    }
}
