package com.finpocket.budget

import android.graphics.*
import androidx.core.content.FileProvider
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import org.junit.Assert.*
import org.junit.Test

class ReceiptReaderTest {
    @Test fun tiltedLinesAndLowContrast() {
        val src=Bitmap.createBitmap(960,720,Bitmap.Config.ARGB_8888)
        try {
            val canvas=Canvas(src)
            canvas.drawColor(Color.LTGRAY)
            assertEquals(0f,correctionDegrees(src),0f)
            canvas.rotate(5f,480f,360f)
            val pen=Paint().apply { color=Color.DKGRAY }
            for(i in 1..8) canvas.drawRect(100f,i*75f,850f,i*75f+10f,pen)
            assertEquals(-5f,correctionDegrees(src),0.6f)
        } finally { src.recycle() }
    }
    @Test fun localSyntheticReceiptAndInvalidInput(){
        val ctx=InstrumentationRegistry.getInstrumentation().targetContext
        val dir=File(ctx.cacheDir,"receipt-input").apply { mkdirs() }
        val file=File.createTempFile("fixture-", ".jpg",dir)
        try {
            val uri=FileProvider.getUriForFile(ctx,ctx.packageName+".receipts",file)
            assertTrue(runCatching { receiptBitmap(ctx,uri) }.isFailure)
            val bitmap=Bitmap.createBitmap(1200,600,Bitmap.Config.ARGB_8888)
            Canvas(bitmap).apply {
                drawColor(Color.WHITE)
                val ink=Paint(Paint.ANTI_ALIAS_FLAG).apply { color=Color.BLACK; textSize=88f }
                drawText("DEMO SHOP",70f,165f,ink)
                drawText("TOTAL 15.00 AZN",70f,340f,ink)
            }
            file.outputStream().use { check(bitmap.compress(Bitmap.CompressFormat.JPEG,95,it)) }
            bitmap.recycle()
            val input=receiptBitmap(ctx,uri)
            try {
                val result=LocalReceiptReader.read(input)
                assertTrue(result.contains("TOTAL",true))
                assertTrue(result.replace(" ","").contains("15.00"))
            } finally { input.recycle() }
        } finally { file.delete() }
    }
}
