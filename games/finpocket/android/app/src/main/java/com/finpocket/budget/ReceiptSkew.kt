package com.finpocket.budget

import android.graphics.Bitmap
import kotlin.math.*

// Maximise alignment of ink along text baselines. Skip noisy/dark or inconclusive pages.
internal fun correctionDegrees(bitmap:Bitmap):Float {
    val scale=min(1.0,480.0/max(bitmap.width,bitmap.height))
    val w=(bitmap.width*scale).roundToInt().coerceAtLeast(1)
    val h=(bitmap.height*scale).roundToInt().coerceAtLeast(1)
    if(min(w,h)<48) return 0f
    val thumb=Bitmap.createScaledBitmap(bitmap,w,h,true)
    val pixels=IntArray(w*h)
    try { thumb.getPixels(pixels,0,w,0,0,w,h) } finally { if(thumb!==bitmap) thumb.recycle() }
    val points=IntArray(w*h)
    var count=0
    for(y in 2 until h-2) for(x in 2 until w-2) {
        val i=y*w+x
        val intensity=pixels[i] shr 8 and 255
        if(intensity<160 && (pixels[i-2*w] shr 8 and 255)-intensity>38) points[count++]=i
    }
    if(count<90 || count>w*h/4) return 0f
    fun score(halfDegrees:Int):Long {
        val slope=tan(Math.toRadians(halfDegrees/2.0))
        val offsets=IntArray(w){ ((it-w/2)*slope).roundToInt()+64 }
        val bins=IntArray(h+128)
        for(i in 0 until count) {
            val p=points[i]
            bins[p/w+offsets[p%w]]++
        }
        return bins.sumOf { it.toLong()*it }
    }
    val base=score(0)
    var best=base
    var angle=0
    for(step in -20..20) {
        val value=score(step)
        if(value>best) { best=value; angle=step }
    }
    return if(best>base*1.2) angle/2f else 0f
}
