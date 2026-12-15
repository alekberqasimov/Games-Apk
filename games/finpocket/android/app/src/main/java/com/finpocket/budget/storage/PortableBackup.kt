package com.finpocket.budget.storage

import java.io.*
import java.nio.ByteBuffer
import java.nio.charset.CodingErrorAction
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/** Experimental version 1 envelope; standard JCA primitives, fixed bounded KDF profile. */
internal object PortableBackup {
    const val MAX_PAYLOAD=8*1024*1024
    private const val ITERATIONS=600_000
    private val magic=byteArrayOf(70,80,66,75,1)
    private const val HEADER=5+16+12
    const val MAX_FILE=MAX_PAYLOAD+33+16
    fun validPassword(password:CharArray)=password.size in 12..128 && password.any{!it.isWhitespace()}
    private fun crypt(mode:Int,password:CharArray,salt:ByteArray,nonce:ByteArray,header:ByteArray,input:ByteArray,offset:Int,length:Int):ByteArray{
        require(validPassword(password))
        val spec=PBEKeySpec(password,salt,ITERATIONS,256)
        val raw=try{SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded}finally{spec.clearPassword()}
        try{
            return Cipher.getInstance("AES/GCM/NoPadding").run{
                init(mode,SecretKeySpec(raw,"AES"),GCMParameterSpec(128,nonce))
                updateAAD(header)
                doFinal(input,offset,length)
            }
        }finally{raw.fill(0)}
    }
    fun seal(payload:ByteArray,password:CharArray):ByteArray{
        require(payload.size in 1..MAX_PAYLOAD)
        val random=SecureRandom()
        val salt=ByteArray(16).also{random.nextBytes(it)}
        val nonce=ByteArray(12).also{random.nextBytes(it)}
        val header=magic+salt+nonce
        return header+crypt(Cipher.ENCRYPT_MODE,password,salt,nonce,header,payload,0,payload.size)
    }
    fun open(file:ByteArray,password:CharArray):ByteArray{
        require(file.size in (HEADER+17)..MAX_FILE)
        require(file.copyOfRange(0,5).contentEquals(magic))
        val header=file.copyOfRange(0,HEADER)
        return crypt(Cipher.DECRYPT_MODE,password,header.copyOfRange(5,21),header.copyOfRange(21,33),header,file,HEADER,file.size-HEADER)
            .also{require(it.size in 1..MAX_PAYLOAD)}
    }
    fun readBounded(input:InputStream):ByteArray{
        val out=ByteArrayOutputStream()
        val buf=ByteArray(8192)
        while(true){
            val n=input.read(buf)
            if(n<0)break
            require(n>0 && out.size()<=MAX_FILE-n)
            out.write(buf,0,n)
        }
        return out.toByteArray()
    }
}

/** Schema-5/6 logical data only; never serialize keys, SQLite files or preferences. */
internal object LogicalBackup {
    data class Column(val name:String,val integer:Boolean,val nullable:Boolean)
    data class Table(val name:String,val columns:List<Column>,val keys:List<String>,val maxRows:Int)
    val tables=listOf(
        Table("accounts",listOf(Column("id",false,false),Column("currency",false,false),Column("openingMinor",true,false),Column("label",false,true)),listOf("id"),30),
        Table("categories",listOf(Column("id",false,false),Column("kind",false,false),Column("parentId",false,true),Column("archived",true,false),Column("label",false,true)),listOf("id"),80),
        Table("entries",listOf(Column("id",false,false),Column("kind",false,false),Column("accountId",false,false),Column("minor",true,false),Column("currency",false,false),Column("epochDay",true,false),Column("categoryId",false,true),Column("destinationId",false,true),Column("refundOf",false,true)),listOf("id"),500),
        Table("entry_audit",listOf(Column("sequence",true,false),Column("entryId",false,false),Column("action",false,false),Column("atMillis",true,false),Column("beforeJson",false,true),Column("afterJson",false,true),Column("beforeFieldsJson",false,true),Column("afterFieldsJson",false,true)),listOf("sequence"),2000),
        Table("field_definitions",listOf(Column("id",false,false),Column("categoryId",false,false),Column("label",false,false),Column("type",false,false),Column("required",true,false),Column("archived",true,false)),listOf("id"),1000),
        Table("field_options",listOf(Column("fieldId",false,false),Column("position",true,false),Column("value",false,false)),listOf("fieldId","position"),10000),
        Table("field_values",listOf(Column("entryId",false,false),Column("fieldId",false,false),Column("value",false,false)),listOf("entryId","fieldId"),20000),
        Table("budgets",listOf(Column("cycle",false,false),Column("startDay",true,false),Column("currency",false,false),Column("scopeKey",false,false),Column("categoryId",false,true),Column("ceilingMinor",true,false),Column("carryMinor",true,false)),listOf("cycle","startDay","currency","scopeKey"),1000),
        Table("saving_goals",listOf(Column("id",false,false),Column("name",false,false),Column("currency",false,false),Column("targetMinor",true,false),Column("initialMinor",true,false),Column("startDay",true,false),Column("dueDay",true,false),Column("frequency",false,false),Column("customDays",true,false),Column("priority",false,false),Column("mode",false,false)),listOf("id"),100),
        Table("goal_movements",listOf(Column("id",false,false),Column("goalId",false,false),Column("currency",false,false),Column("sequence",true,false),Column("epochDay",true,false),Column("kind",false,false),Column("amountMinor",true,false)),listOf("id"),2000),
        Table("goal_wallet_links",listOf(Column("goalId",false,false),Column("accountId",false,false)),listOf("goalId"),100),
        Table("goal_transfer_links",listOf(Column("movementId",false,false),Column("entryId",false,false)),listOf("movementId"),2000),
        Table("scheduled_payments",listOf(Column("id",false,false),Column("label",false,false),Column("kind",false,false),Column("accountId",false,false),Column("categoryId",false,false),Column("minor",true,false),Column("currency",false,false),Column("startDay",true,false),Column("localTime",false,false),Column("zone",false,false),Column("recurrence",false,false),Column("interval",true,false),Column("endDay",true,true),Column("enabled",true,false)),listOf("id"),100),
        Table("scheduled_resolutions",listOf(Column("paymentId",false,false),Column("epochDay",true,false),Column("decision",false,false),Column("entryId",false,true),Column("atMillis",true,false)),listOf("paymentId","epochDay"),2000)
    )
    data class Summary(val accounts:Int,val entries:Int,val budgets:Int,val goals:Int,val plans:Int)
    private class BoundedOutput:ByteArrayOutputStream(){
        override fun write(b:Int){require(size()<PortableBackup.MAX_PAYLOAD);super.write(b)}
        override fun write(b:ByteArray,off:Int,len:Int){require(len>=0 && size()<=PortableBackup.MAX_PAYLOAD-len);super.write(b,off,len)}
        fun wipe(){buf.fill(0);reset()}
    }
    fun encode(rows:Map<String,List<List<Any?>>>):ByteArray{
        require(rows.keys==tables.map{it.name}.toSet())
        val buffer=BoundedOutput()
        try{
            val out=DataOutputStream(buffer)
            out.writeInt(6)
            tables.forEach{table->
                val records=rows.getValue(table.name)
                require(records.size<=table.maxRows)
                out.writeInt(records.size)
                records.forEach{row->
                    require(row.size==table.columns.size)
                    table.columns.zip(row).forEach{(column,value)->
                        if(value==null){require(column.nullable);out.writeByte(0)}
                        else{
                            out.writeByte(1)
                            if(column.integer){require(value is Long);out.writeLong(value)}
                            else{
                                require(value is String)
                                val bytes=value.toByteArray(Charsets.UTF_8)
                                require(bytes.size<=65536)
                                out.writeInt(bytes.size);out.write(bytes)
                            }
                        }
                    }
                }
            }
            out.flush()
            return buffer.toByteArray()
        }finally{buffer.wipe()}
    }
    data class Decoded(val rows:Map<String,List<List<Any?>>>){
        fun summary()=Summary(rows.getValue("accounts").size,rows.getValue("entries").size,rows.getValue("budgets").size,rows.getValue("saving_goals").size,rows.getValue("scheduled_payments").size)
    }
    fun inspect(payload:ByteArray):Summary=decode(payload).summary()
    fun decode(payload:ByteArray):Decoded{
        require(payload.size in 1..PortableBackup.MAX_PAYLOAD)
        val input=DataInputStream(ByteArrayInputStream(payload))
        val version=input.readInt()
        require(version==5||version==6)
        val layout=if(version==5)tables.map{if(it.name=="entries")it.copy(columns=it.columns.filterNot{c->c.name=="refundOf"})else it}else tables
        val result=linkedMapOf<String,List<List<Any?>>>()
        layout.forEach{table->
            val count=input.readInt()
            require(count in 0..table.maxRows)
            val records=ArrayList<List<Any?>>(count)
            val keyIndexes=table.keys.map{key->table.columns.indexOfFirst{it.name==key}}
            val seen=mutableSetOf<List<Any?>>()
            repeat(count){
                val row=table.columns.map{column->
                    when(input.readUnsignedByte()){
                        0->{require(column.nullable);null}
                        1->if(column.integer)input.readLong().also{n->
                            if(column.name in setOf("archived","required","enabled"))require(n==0L||n==1L)
                            if(column.name in setOf("position","customDays","interval"))require(n in 0L..Int.MAX_VALUE.toLong())
                        }else{
                            val size=input.readInt()
                            require(size in 0..65536 && size<=input.available())
                            val bytes=ByteArray(size)
                            try{
                                input.readFully(bytes)
                                Charsets.UTF_8.newDecoder().onMalformedInput(CodingErrorAction.REPORT).onUnmappableCharacter(CodingErrorAction.REPORT).decode(ByteBuffer.wrap(bytes)).toString()
                            }finally{bytes.fill(0)}
                        }
                        else->error("Unsupported value tag")
                    }
                }
                require(seen.add(keyIndexes.map{row[it]}))
                records.add(if(version==5&&table.name=="entries")row+listOf(null)else row)
            }
            result[table.name]=records
        }
        require(input.read()==-1 && result.getValue("accounts").isNotEmpty())
        return Decoded(result)
    }
}
