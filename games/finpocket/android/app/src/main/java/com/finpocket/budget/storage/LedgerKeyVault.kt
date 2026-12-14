package com.finpocket.budget.storage

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import java.io.File
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Private synthetic-storage spike. No UI call site. Android Keystore protects a
 * random database passphrase; it is never saved as plaintext or printed.
 * Single process only. No automatic recovery or deletion.
 */
internal object LedgerKeyVault {
    const val DB_NAME = "finpocket_synthetic_storage_v1.db"
    const val WRAPPED_NAME = "finpocket_synthetic_storage_v1.key"
    const val ALIAS = "finpocket.synthetic.storage.wrap.v1"
    private const val VERSION: Byte = 1
    private const val NONCE_BYTES = 12
    private const val SECRET_BYTES = 32
    private const val SEALED_BYTES = SECRET_BYTES + 16

    @Synchronized
    fun obtain(context: Context): ByteArray = obtain(context,false)

    private fun obtain(context: Context, checkingNewEnvelope:Boolean): ByteArray {
        val app = context.applicationContext
        val file = File(app.noBackupFilesDir, WRAPPED_NAME)
        val atomic = AtomicFile(file)
        val db = app.getDatabasePath(DB_NAME)
        val dbExists = listOf(db, File(db.path+"-wal"), File(db.path+"-shm"), File(db.path+"-journal")).any { it.exists() }
        val envelopeExists = file.exists() || File(file.path+".bak").exists()
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val aad = (app.packageName + ":" + ALIAS + ":1").toByteArray(Charsets.UTF_8)

        if (envelopeExists) {
            // Existing envelope plus a missing DB is an inconsistent state, not a new ledger.
            // Only the same first initialization may verify its envelope before DB creation.
            check(checkingNewEnvelope || db.isFile) { "Storage recovery required" }
            val key = keyStore.getKey(ALIAS,null) as? SecretKey ?: error("Storage key unavailable")
            val data = ByteArray(1 + NONCE_BYTES + SEALED_BYTES)
            atomic.openRead().use { input ->
                java.io.DataInputStream(input).readFully(data)
                check(input.read() == -1) { "Invalid key envelope size" }
            }
            check(data[0] == VERSION) { "Unsupported key envelope version" }
            return Cipher.getInstance("AES/GCM/NoPadding").run {
                init(Cipher.DECRYPT_MODE,key,GCMParameterSpec(128,data.copyOfRange(1,1+NONCE_BYTES)))
                updateAAD(aad)
                doFinal(data,1+NONCE_BYTES,SEALED_BYTES).also { check(it.size == SECRET_BYTES) }
            }
        }

        // An interrupted or inconsistent initialization requires explicit recovery,
        // never an implicit replacement key for a possibly existing ledger.
        check(!dbExists && !File(file.path+".new").exists() && !keyStore.containsAlias(ALIAS)) {
            "Storage recovery required"
        }
        val wrappingKey = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore").run {
            init(KeyGenParameterSpec.Builder(ALIAS,KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setKeySize(256)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setRandomizedEncryptionRequired(true)
                .build())
            generateKey()
        }
        val secret = ByteArray(SECRET_BYTES).also { SecureRandom().nextBytes(it) }
        try {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE,wrappingKey)
            cipher.updateAAD(aad)
            val sealed = cipher.doFinal(secret)
            check(cipher.iv.size == NONCE_BYTES && sealed.size == SEALED_BYTES)
            val out = atomic.startWrite()
            try {
                out.write(byteArrayOf(VERSION))
                out.write(cipher.iv)
                out.write(sealed)
                atomic.finishWrite(out)
            } catch (e: Exception) {
                atomic.failWrite(out)
                throw e
            }
            // Verify durable envelope by reopening and authenticating it.
            val recovered = obtain(app,true)
            try { check(java.security.MessageDigest.isEqual(secret,recovered)) }
            finally { recovered.fill(0) }
            return secret
        } catch (e: Exception) {
            secret.fill(0)
            throw e
        }
    }
}
