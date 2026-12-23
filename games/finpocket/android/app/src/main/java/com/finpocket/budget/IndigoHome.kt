package com.finpocket.budget

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable internal fun PocketScanGlyph(modifier:Modifier,tint:Color){
    Canvas(modifier){
        val w=size.width
        val h=size.height
        fun segment(a:Float,b:Float,c:Float,d:Float)=drawLine(tint,Offset(w*a,h*b),Offset(w*c,h*d),w*.083f)
        for(x in listOf(.1f,.9f))for(y in listOf(.1f,.9f)){
            segment(x,y,if(x<.5f).32f else .68f,y)
            segment(x,y,x,if(y<.5f).32f else .68f)
        }
        segment(.06f,.5f,.94f,.5f)
        segment(.33f,.31f,.67f,.31f)
        segment(.33f,.69f,.56f,.69f)
    }
}

@Composable internal fun PocketReceiptAction(open:()->Unit){
    val forest=Color(0xFF133C32)
    Surface(onClick=open,modifier=Modifier.fillMaxWidth().testTag("home-scan"),shape=RoundedCornerShape(22.dp),color=Color(0xFFC2F7D4),contentColor=forest){
        Row(Modifier.padding(14.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
            Surface(color=forest,shape=RoundedCornerShape(15.dp)){
                PocketScanGlyph(Modifier.padding(11.dp).size(26.dp),Color(0xFFC2F7D4))
            }
            Column(Modifier.weight(1f)){
                Text(stringResource(R.string.pocket_scan),fontSize=17.sp,fontWeight=FontWeight.Bold)
                Text(stringResource(R.string.pocket_source),fontSize=13.sp,lineHeight=18.sp)
            }
            Text("›",fontSize=26.sp)
        }
    }
}

@Composable internal fun IndigoBalance(total:String,income:String,expense:String,period:String,hidden:Boolean,toggle:()->Unit){
    val soft=Color(0xFFDFE2FF)
    val desc=stringResource(R.string.pocket_visibility)
    Surface(Modifier.fillMaxWidth().testTag("indigo-balance"),shape=RoundedCornerShape(25.dp),color=Color(0xFF202864),contentColor=Color.White){
        Box{
            Canvas(Modifier.matchParentSize()){
                val w=size.width
                val h=size.height
                repeat(9){i->
                    val y=h*(.51f-.02f*i)
                    drawPath(Path().apply{
                        moveTo(w*.54f,y)
                        cubicTo(w*.82f,y,w*.69f,y-h*.38f,w*1.05f,y-h*.29f)
                    },Color(0x457684EC),style=Stroke(1.dp.toPx()))
                }
            }
            Column(Modifier.fillMaxWidth().padding(horizontal=19.dp,vertical=12.dp)){
                Row(verticalAlignment=Alignment.CenterVertically){
                    Text(stringResource(R.string.balance),Modifier.weight(1f),color=soft,style=MaterialTheme.typography.bodyMedium)
                    IconToggleButton(checked=hidden,onCheckedChange={toggle()},modifier=Modifier.testTag("home-hide").semantics{contentDescription=desc}){
                        Canvas(Modifier.size(24.dp,16.dp)){
                            drawOval(Color.White,style=Stroke(1.7.dp.toPx()))
                            drawCircle(Color.White,4.dp.toPx())
                            if(hidden)drawLine(Color.White,Offset.Zero,Offset(size.width,size.height),2.dp.toPx())
                        }
                    }
                }
                Text(if(hidden)"••••••" else total,fontWeight=FontWeight.Bold,fontSize=if(total.length>15)23.sp else 31.sp,lineHeight=36.sp)
                Spacer(Modifier.height(14.dp))
                HorizontalDivider(color=Color(0xFF505B92))
                Text(period,color=soft,style=MaterialTheme.typography.labelSmall,modifier=Modifier.padding(vertical=6.dp))
                Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){
                    listOf(income,expense).forEachIndexed{i,value->
                        Column(Modifier.weight(1f)){
                            Text(stringResource(if(i==0)R.string.demo_income else R.string.demo_expense),color=soft,style=MaterialTheme.typography.labelMedium)
                            Text(if(hidden)"••••" else value,fontSize=16.sp,fontWeight=FontWeight.Bold,color=if(i==0)Color(0xFFC2F7D4) else Color.White)
                        }
                    }
                }
            }
        }
    }
}
