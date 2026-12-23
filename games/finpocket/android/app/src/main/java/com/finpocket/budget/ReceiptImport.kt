package com.finpocket.budget

import android.content.Context
import android.graphics.*
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.exifinterface.media.ExifInterface
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlinx.coroutines.*
import java.io.File

internal fun interface ReceiptReader { fun read(image: Bitmap): String }

internal object LocalReceiptReader : ReceiptReader {
    override fun read(image: Bitmap): String {
        val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        return try {
            Tasks.await(reader.process(InputImage.fromBitmap(image,0))).text.take(16000)
        } finally { reader.close() }
    }
}

internal fun receiptBitmap(context: Context, uri: Uri): Bitmap {
    require(uri.scheme=="content")
    fun stream() = requireNotNull(context.contentResolver.openInputStream(uri))
    val opt = BitmapFactory.Options().apply { inJustDecodeBounds=true }
    stream().use { BitmapFactory.decodeStream(it,null,opt) }
    require(opt.outWidth in 1..30000 && opt.outHeight in 1..30000)
    while(maxOf(opt.outWidth,opt.outHeight)/opt.inSampleSize.coerceAtLeast(1)>2304)
        opt.inSampleSize=opt.inSampleSize.coerceAtLeast(1)*2
    opt.inJustDecodeBounds=false
    val orientation=stream().use { runCatching { ExifInterface(it).orientationValue() }.getOrDefault(0) }
    val src=requireNotNull(stream().use { BitmapFactory.decodeStream(it,null,opt) })
    val correction=correctionDegrees(src)
    val matrix=Matrix().apply {
        if(orientation in listOf(2,4,5,7)) postScale(-1f,1f)
        postRotate(when(orientation){3,4->180f; 6,7->90f; 5,8->270f; else->0f})
    }
    matrix.postRotate(if(orientation in listOf(2,4,5,7)) -correction else correction)
    val bounds=RectF(0f,0f,src.width.toFloat(),src.height.toFloat())
    matrix.mapRect(bounds)
    matrix.postTranslate(-bounds.left,-bounds.top)
    return try {
        val result=Bitmap.createBitmap(bounds.width().toInt(),bounds.height().toInt(),Bitmap.Config.ARGB_8888)
        val paint=Paint(Paint.FILTER_BITMAP_FLAG).apply {
            colorFilter=ColorMatrixColorFilter(floatArrayOf(
                1.15f,0f,0f,0f,-16f,0f,1.15f,0f,0f,-16f,0f,0f,1.15f,0f,-16f,0f,0f,0f,1f,0f))
        }
        Canvas(result).apply { drawColor(Color.WHITE); drawBitmap(src,matrix,paint) }
        result
    } finally { src.recycle() }
}
private fun ExifInterface.orientationValue()=getAttributeInt(ExifInterface.TAG_ORIENTATION,1)

@Composable
internal fun ReceiptImport() {
    val ctx=LocalContext.current.applicationContext
    val scope=rememberCoroutineScope()
    var busy by remember { mutableStateOf(false) }
    var failed by remember { mutableStateOf(false) }
    var raw by remember { mutableStateOf("") }
    val dir=remember { File(ctx.cacheDir,"receipt-input") }
    var photo by remember { mutableStateOf<File?>(null) }
    var job by remember { mutableStateOf<Job?>(null) }
    DisposableEffect(ctx) {
        val callbacks=object:android.content.BroadcastReceiver() {
            override fun onReceive(context:Context,intent:android.content.Intent) { job?.cancel(); raw=""; photo?.delete(); photo=null }
        }
        androidx.core.content.ContextCompat.registerReceiver(ctx,callbacks,
            android.content.IntentFilter(android.content.Intent.ACTION_SCREEN_OFF),
            androidx.core.content.ContextCompat.RECEIVER_NOT_EXPORTED)
        onDispose { ctx.unregisterReceiver(callbacks) }
    }
    fun clearPhoto() { photo?.delete(); photo=null }
    LaunchedEffect(dir) { withContext(Dispatchers.IO) {
        dir.listFiles()?.filter { it.name.startsWith("scan-") && it != photo }?.forEach { it.delete() }
    } }
    DisposableEffect(Unit) { onDispose { job?.cancel(); clearPhoto() } }
    LaunchedEffect(raw) { if(raw.isNotEmpty()){ delay(120000); raw="" } }
    fun scan(uri:Uri?) {
        if(uri==null){ clearPhoto(); busy=false; return }
        busy=true
        job=scope.launch {
            try {
                val result=withTimeout(45000) {
                    withContext(Dispatchers.IO) {
                        val bitmap=receiptBitmap(ctx,uri)
                        try { LocalReceiptReader.read(bitmap) } finally { bitmap.recycle() }
                    }
                }
                raw=result
                failed=result.isBlank()
            } catch(e:TimeoutCancellationException){ failed=true }
              catch(e:CancellationException){ throw e }
              catch(_:Exception){ failed=true }
            finally { clearPhoto(); busy=false }
        }
    }
    fun uri(file:File)=FileProvider.getUriForFile(ctx,ctx.packageName+".receipts",file)
    val camera=rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        scan(if(ok) photo?.let { uri(it) } else null)
    }
    val picker=rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { scan(it) }
    if(busy) {
        LinearProgressIndicator(Modifier.fillMaxWidth())
        TextButton(onClick={job?.cancel();raw=""}){Text(stringResource(android.R.string.cancel))}
    } else if(raw.isEmpty()) {
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)){
            OutlinedButton(modifier=Modifier.weight(1f).testTag("receipt-camera"),onClick={
                failed=false
                try {
                    dir.mkdirs()
                    val target=File.createTempFile("scan-", ".jpg",dir)
                    photo=target
                    camera.launch(uri(target))
                } catch(_:Exception){ clearPhoto();failed=true }
            }) { Text(stringResource(R.string.receipt_camera)) }
            OutlinedButton(modifier=Modifier.weight(1f).testTag("receipt-picker"),onClick={
                failed=false
                try { picker.launch("image/*") } catch(_:Exception){ failed=true }
            }) { Text(stringResource(R.string.receipt_picker)) }
        }
        if(failed) Text(stringResource(R.string.receipt_failure),color=MaterialTheme.colorScheme.error)
    } else {
        OutlinedTextField(value=raw,onValueChange={raw=it.take(16000)},maxLines=7,
            modifier=Modifier.fillMaxWidth().testTag("receipt-review"),
            label={Text(stringResource(R.string.receipt_review))})
        TextButton(onClick={raw=""}) { Text(stringResource(android.R.string.cancel)) }
    }
}
