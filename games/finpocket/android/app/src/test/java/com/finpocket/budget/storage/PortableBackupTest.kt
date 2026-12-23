package com.finpocket.budget.storage

import org.junit.Assert.*
import org.junit.Test

class PortableBackupTest {
    private val password="synthetic-test-secret".toCharArray()
    @Test fun authenticatedRoundtripAndFreshRandomness(){
        val payload="fictional".toByteArray()
        val first=PortableBackup.seal(payload,password)
        val second=PortableBackup.seal(payload,password)
        assertFalse(first.contentEquals(second))
        assertArrayEquals(payload,PortableBackup.open(first,password))
        assertArrayEquals(payload,PortableBackup.open(second,password))
    }
    @Test fun wrongPasswordAndTamperedTagRejected(){
        val file=PortableBackup.seal(byteArrayOf(7),password)
        assertTrue(runCatching{PortableBackup.open(file,"different-secret".toCharArray())}.isFailure)
        file[file.lastIndex]=(file.last().toInt() xor 1).toByte()
        assertTrue(runCatching{PortableBackup.open(file,password)}.isFailure)
    }
    @Test fun logicalSnapshotStrictSchemaAndTrailingBytes(){
        val rows=LogicalBackup.tables.associate{it.name to emptyList<List<Any?>>()}.toMutableMap()
        rows["accounts"]=listOf(listOf("cash","AZN",0L,null))
        val payload=LogicalBackup.encode(rows)
        assertEquals(1,LogicalBackup.inspect(payload).accounts)
        assertTrue(runCatching{LogicalBackup.inspect(payload+byteArrayOf(0))}.isFailure)
        assertTrue(runCatching{LogicalBackup.inspect(payload.copyOf(payload.size-1))}.isFailure)
    }
    @Test fun boundsAndInvalidPassword(){
        assertFalse(PortableBackup.validPassword("short".toCharArray()))
        assertTrue(runCatching{PortableBackup.open(ByteArray(10),password)}.isFailure)
        assertTrue(runCatching{PortableBackup.seal(ByteArray(PortableBackup.MAX_PAYLOAD+1),password)}.isFailure)
    }
}
