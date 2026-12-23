package com.finpocket.budget.storage

import com.finpocket.budget.domain.*
import java.math.BigDecimal
import java.time.LocalDate

/** Fixed UTF-8 CSV exchange, not a complete backup. No custom values/audit exported. */
internal object JournalCsv{
    const val MAX_BYTES=1024*1024
    val header=listOf("id","date","kind","wallet_id","category_id","currency","amount","destination_id","refund_of")
    private fun quote(value:String):String{
        // Neutralize formula-leading text; numeric amount is always positive canonical decimal.
        val safe=if(value.trimStart().firstOrNull() in listOf('=','+','-','@')||value.firstOrNull() in listOf('\t','\r','\n'))"'"+value else value
        return "\""+safe.replace("\"","\"\"")+"\""
    }
    fun export(book:DemoBook):ByteArray{
        val out=StringBuilder(header.joinToString(",")+"\r\n")
        book.entries.sortedWith(compareBy<Entry>{it.date}.thenBy{it.id}).forEach{e->
            val decimal=BigDecimal.valueOf(e.amount.minor.toLong(),java.util.Currency.getInstance(e.amount.currency).defaultFractionDigits).toPlainString()
            out.append(listOf(e.id,e.date.toString(),e.kind.name,e.accountId,e.categoryId.orEmpty(),e.amount.currency,decimal,e.destinationId.orEmpty(),e.refundOf.orEmpty()).joinToString(","){quote(it)}).append("\r\n")
        }
        return out.toString().toByteArray(Charsets.UTF_8).also{require(it.size<=MAX_BYTES)}
    }
    fun readBounded(input:java.io.InputStream):ByteArray{
        val out=java.io.ByteArrayOutputStream()
        val buffer=ByteArray(8192)
        while(true){val n=input.read(buffer);if(n<0)break;require(n>0&&out.size()<=MAX_BYTES-n);out.write(buffer,0,n)}
        return out.toByteArray()
    }
    private fun parse(bytes:ByteArray):List<List<String>>{
        require(bytes.size in 1..MAX_BYTES)
        val text=Charsets.UTF_8.newDecoder().onMalformedInput(java.nio.charset.CodingErrorAction.REPORT).onUnmappableCharacter(java.nio.charset.CodingErrorAction.REPORT).decode(java.nio.ByteBuffer.wrap(bytes)).toString().removePrefix("\uFEFF")
        val rows=mutableListOf<List<String>>()
        val row=mutableListOf<String>()
        val cell=StringBuilder()
        var quoted=false;var ended=false;var atStart=true;var i=0
        fun finishCell(){require(row.size<9);row.add(cell.toString());cell.setLength(0);atStart=true;ended=false}
        fun finishRow(){finishCell();require(rows.size<501);rows.add(row.toList());row.clear()}
        while(i<text.length){
            val c=text[i++]
            if(quoted){
                if(c=='"'){if(i<text.length&&text[i]=='"'){cell.append('"');i++}else{quoted=false;ended=true}}
                else{require(c!='\r'&&c!='\n'&&!c.isISOControl());cell.append(c)}
            }else when(c){
                '"'->{require(atStart&&!ended);quoted=true;atStart=false}
                ','->finishCell()
                '\r','\n'->{if(c=='\r'&&i<text.length&&text[i]=='\n')i++;finishRow()}
                else->{require(!ended&&!c.isISOControl());cell.append(c);atStart=false}
            }
            require(cell.length<=512)
        }
        require(!quoted)
        if(row.isNotEmpty()||cell.isNotEmpty()||ended)finishRow()
        require(rows.firstOrNull()==header && rows.drop(1).all{it.size==9})
        return rows.drop(1)
    }
    data class Preview(val additions:List<Entry>,val duplicates:Int)
    fun preview(snapshot:CalendarSnapshot,bytes:ByteArray):Preview{
        val b=snapshot.finance.journal
        val seen=mutableSetOf<String>()
        val existing=b.entries.associateBy{it.id}
        val additions=mutableListOf<Entry>();var duplicates=0
        var staged=snapshot
        parse(bytes).forEach{r->
            val id=r[0];require(id.isNotBlank()&&id.length<=128&&seen.add(id))
            val kind=EntryKind.valueOf(r[2])
            val date=LocalDate.parse(r[1]);require(date.year in 1900..2100)
            val entry=Entry(id,kind,r[3],DemoBook.parseAmount(r[6],r[5]),date,r[4].ifEmpty{null},r[7].ifEmpty{null},r[8].ifEmpty{null})
            val prior=existing[id]
            if(prior!=null){require(prior==entry);duplicates++}
            else{
                require(id.matches(Regex("[A-Za-z0-9_-]{1,128}")))
                require(kind==EntryKind.INCOME||kind==EntryKind.EXPENSE)
                require(b.audit.none{it.entryId==id})
                // An equivalent transaction with another ID must be reviewed manually.
                require((b.entries+additions).none{it.copy(id=id)==entry})
                staged=staged.applyPreview(JournalCommand.PutEntry(entry,emptyMap()))
                additions.add(entry)
            }
        }
        return Preview(additions,duplicates)
    }
}
