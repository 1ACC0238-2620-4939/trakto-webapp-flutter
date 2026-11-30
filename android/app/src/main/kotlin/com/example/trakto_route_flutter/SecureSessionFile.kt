package com.example.trakto_route_flutter

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

// The key is non-exportable through the Android Keystore API. Never persist plaintext.
internal class SecureSessionFile(context: Context, private val name: String = "trakto-session-v2") {
    private val file = AtomicFile(File(context.noBackupFilesDir, "$name.bin"))
    private val alias = "$name-aes"

    // AtomicFile.exists() is hidden in the framework SDK. Include recovery files.
    private fun hasSessionFiles(): Boolean {
        val base = file.baseFile
        return base.exists() || File(base.path + ".bak").exists() ||
            File(base.path + ".new").exists()
    }

    private fun key(create: Boolean): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getKey(alias, null) as? SecretKey
        if (existing != null) return existing
        check(create) { "Session key unavailable" }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply {
            init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setRandomizedEncryptionRequired(true)
                .build())
        }.generateKey()
    }

    @Synchronized fun write(value: String) {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key(true))
        val iv = cipher.iv
        check(iv.size == 12)
        val bytes = byteArrayOf(2) + iv + cipher.doFinal(value.toByteArray(Charsets.UTF_8))
        val stream = file.startWrite()
        try { stream.write(bytes); file.finishWrite(stream) }
        catch (e: Exception) { file.failWrite(stream); throw e }
    }

    @Synchronized fun read(): String? {
        if (!hasSessionFiles()) return null
        return try {
            val bytes = file.readFully()
            check(bytes.size >= 29 && bytes[0] == 2.toByte())
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, key(false), GCMParameterSpec(128, bytes.copyOfRange(1, 13)))
            cipher.doFinal(bytes.copyOfRange(13, bytes.size)).toString(Charsets.UTF_8)
        } catch (_: Exception) { clear(); null }
    }

    @Synchronized fun clear() {
        file.delete()
        check(!hasSessionFiles()) { "Session could not be removed" }
    }
}
