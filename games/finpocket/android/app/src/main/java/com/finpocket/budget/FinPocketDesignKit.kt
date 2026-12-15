package com.finpocket.budget
import android.content.SharedPreferences
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

internal enum class VisualSkin { EMERALD, COBALT, OBSIDIAN;
    companion object { fun restore(key:String?)=entries.firstOrNull{it.name==key}?:EMERALD }
}
internal fun designColors(skin:VisualSkin,dark:Boolean):ColorScheme{
    val p=when(skin){VisualSkin.EMERALD->Color(0xFF12644F);VisualSkin.COBALT->Color(0xFF4059AE);VisualSkin.OBSIDIAN->Color(0xFF126A67)}
    val l=when(skin){VisualSkin.EMERALD->Color(0xFFD8F3E8);VisualSkin.COBALT->Color(0xFFE3E8FF);VisualSkin.OBSIDIAN->Color(0xFFD1F0EE)}
    val bg=when(skin){VisualSkin.EMERALD->Color(0xFFF4F8F6);VisualSkin.COBALT->Color(0xFFF4F5FC);VisualSkin.OBSIDIAN->Color(0xFFF3F6F7)}
    val d=when(skin){VisualSkin.EMERALD->Color(0xFF10241E);VisualSkin.COBALT->Color(0xFF172138);VisualSkin.OBSIDIAN->Color(0xFF111C22)}
    val raised=when(skin){VisualSkin.EMERALD->Color(0xFF203A30);VisualSkin.COBALT->Color(0xFF263552);VisualSkin.OBSIDIAN->Color(0xFF24353C)}
    return if(dark) darkColorScheme(primary=l,onPrimary=d,primaryContainer=raised,onPrimaryContainer=l,background=d,surface=raised,surfaceVariant=raised,secondaryContainer=raised,onBackground=Color(0xFFF3F7FA),onSurface=Color(0xFFF3F7FA),onSurfaceVariant=Color(0xFFDAE4EA))
    else lightColorScheme(primary=p,onPrimary=Color.White,primaryContainer=l,onPrimaryContainer=Color(0xFF182D35),background=bg,surface=Color.White,surfaceVariant=l,secondaryContainer=l,onBackground=Color(0xFF182D35),onSurface=Color(0xFF182D35),onSurfaceVariant=Color(0xFF45565E))
}
internal class CategoryIconPreferences(private val prefs:SharedPreferences){
    private val selections=mutableStateMapOf<String,String>()
    init{prefs.all.forEach{(id,value)->if(id.length<=100&&value is String&&value in CategoryIconCatalog.keys)selections[id]=value}}
    fun icon(id:String)=CategoryIconCatalog.resolve(id,selections[id])
    fun set(id:String,key:String){
        require(id.isNotBlank()&&id.length<=100&&key in CategoryIconCatalog.keys)
        prefs.edit().putString(id,key).apply();selections[id]=key
    }
    fun retain(ids:Set<String>){
        val stale=selections.keys.filter{it !in ids}
        if(stale.isEmpty())return
        val edit=prefs.edit();stale.forEach{edit.remove(it);selections.remove(it)};edit.apply()
    }
}
internal val LocalCategoryIcons=staticCompositionLocalOf<CategoryIconPreferences?>{null}
internal val LocalMotion=staticCompositionLocalOf{true}
private data class IconSpec(val key:String,val image:Int,val title:Int,val tint:Color)
private val iconSpecs=listOf(
    IconSpec("food",R.drawable.fp_ic_food,R.string.fp_icon_food,Color(0xFFF5BE83)),
    IconSpec("shopping",R.drawable.fp_ic_shopping,R.string.fp_icon_shopping,Color(0xFFC8AEFF)),
    IconSpec("transport",R.drawable.fp_ic_transport,R.string.fp_icon_transport,Color(0xFF89C2FF)),
    IconSpec("home",R.drawable.fp_ic_home,R.string.fp_icon_home,Color(0xFFF4AC91)),
    IconSpec("salary",R.drawable.fp_ic_salary,R.string.fp_icon_salary,Color(0xFF8ED8BA)),
    IconSpec("health",R.drawable.fp_ic_health,R.string.fp_icon_health,Color(0xFFFFA7AF)),
    IconSpec("travel",R.drawable.fp_ic_travel,R.string.fp_icon_travel,Color(0xFF9CC8F5)),
    IconSpec("education",R.drawable.fp_ic_education,R.string.fp_icon_education,Color(0xFFB2A9EC)),
    IconSpec("bills",R.drawable.fp_ic_bills,R.string.fp_icon_bills,Color(0xFFEBCB87)),
    IconSpec("gift",R.drawable.fp_ic_gift,R.string.fp_icon_gift,Color(0xFFF3A7C4)),
    IconSpec("entertainment",R.drawable.fp_ic_entertainment,R.string.fp_icon_entertainment,Color(0xFFB6B1FF)),
    IconSpec("coffee",R.drawable.fp_ic_coffee,R.string.fp_icon_coffee,Color(0xFFE4B89A)),
    IconSpec("sport",R.drawable.fp_ic_sport,R.string.fp_icon_sport,Color(0xFF94D9D1)),
    IconSpec("fuel",R.drawable.fp_ic_fuel,R.string.fp_icon_fuel,Color(0xFFF7C677)),
    IconSpec("savings",R.drawable.fp_ic_savings,R.string.fp_icon_savings,Color(0xFFF9D782)),
    IconSpec("investment",R.drawable.fp_ic_investment,R.string.fp_icon_investment,Color(0xFF86D5AE)),
    IconSpec("technology",R.drawable.fp_ic_technology,R.string.fp_icon_technology,Color(0xFFA9C2F5)),
    IconSpec("clothes",R.drawable.fp_ic_clothes,R.string.fp_icon_clothes,Color(0xFFCAB5F3)),
    IconSpec("refund",R.drawable.fp_ic_refund,R.string.fp_icon_refund,Color(0xFF96DCC9)),
    IconSpec("other",R.drawable.fp_ic_other,R.string.fp_icon_other,Color(0xFFC5CDD9))
)
@Composable internal fun CategoryBadge(categoryId:String?,size:Dp=42.dp){
    val id=categoryId.orEmpty()
    val key=LocalCategoryIcons.current?.icon(id)?:CategoryIconCatalog.resolve(id,null)
    IconTile(iconSpecs.first{it.key==key},size)
}
@Composable private fun IconTile(spec:IconSpec,size:Dp=48.dp,selected:Boolean=false){
    val motion=LocalMotion.current
    val animated by animateFloatAsState(if(selected)0.97f else 1f,animationSpec=tween(if(motion)150 else 0),label="icon-selection")
    val shape=RoundedCornerShape(13.dp)
    val scheme=MaterialTheme.colorScheme
    Box(Modifier.size(size).graphicsLayer{scaleX=animated;scaleY=animated}.clip(shape)
        .background(if(selected)scheme.primaryContainer else spec.tint.copy(alpha=.25f))
        .border(if(selected)2.dp else 0.dp,if(selected)scheme.primary else Color.Transparent,shape),
        contentAlignment=Alignment.Center){Icon(painterResource(spec.image),contentDescription=null,tint=scheme.onSurface,modifier=Modifier.size(size*0.60f))}
}
@Composable internal fun CategoryIconDialog(categoryId:String,label:String,onDismiss:()->Unit){
    val store=LocalCategoryIcons.current
    IconPickerDialog(store?.icon(categoryId)?:CategoryIconCatalog.resolve(categoryId,null),label,onDismiss,
        {key->store?.set(categoryId,key);onDismiss()},store!=null)
}
@Composable internal fun CategoryKeyBadge(key:String,size:Dp=42.dp){
    IconTile(iconSpecs.firstOrNull{it.key==key}?:iconSpecs.last(),size)
}
@Composable internal fun IconPickerDialog(initialKey:String,label:String,onDismiss:()->Unit,onSave:(String)->Unit,enabled:Boolean=true){
    var selected by remember(initialKey){mutableStateOf(CategoryIconCatalog.resolve("",initialKey))}
    var query by remember{mutableStateOf("")}
    val localized=iconSpecs.map{it to stringResource(it.title)}
    val filtered=localized.filter{(s,t)->t.contains(query.trim(),true)||s.key.contains(query.trim(),true)}
    AlertDialog(onDismissRequest=onDismiss,title={Text(stringResource(R.string.fp_icon_choose))},text={
        Column(Modifier.heightIn(max=440.dp).verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(12.dp)){
            Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){IconTile(iconSpecs.first{it.key==selected},56.dp,true);Text(label)}
            OutlinedTextField(query,{query=it.take(48)},singleLine=true,label={Text(stringResource(R.string.fp_icon_search))},modifier=Modifier.fillMaxWidth().testTag("icon-search"))
            filtered.chunked(3).forEach{row->
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(4.dp)){
                    row.forEach{(spec,title)->
                        Column(Modifier.weight(1f).selectable(selected=selected==spec.key,role=Role.RadioButton,onClick={selected=spec.key}).testTag("icon-choice-${spec.key}").padding(vertical=4.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(4.dp)){
                            IconTile(spec,48.dp,selected==spec.key)
                            Text(title,style=MaterialTheme.typography.labelSmall,textAlign=TextAlign.Center)
                        }
                    }
                    repeat(3-row.size){Spacer(Modifier.weight(1f))}
                }
            }
            if(filtered.isEmpty())Text(stringResource(R.string.fp_icon_empty))
        }
    },confirmButton={Button(onClick={onSave(selected)},enabled=enabled,modifier=Modifier.testTag("icon-confirm")){Text(stringResource(R.string.demo_save))}},
    dismissButton={TextButton(onClick=onDismiss){Text(stringResource(R.string.demo_cancel))}})
}
@Composable internal fun VisualSkinSettings(skin:VisualSkin,onSelect:(VisualSkin)->Unit,motion:Boolean,onMotion:(Boolean)->Unit){
    Text(stringResource(R.string.fp_skin_title),style=MaterialTheme.typography.titleLarge)
    Text(stringResource(R.string.fp_skin_notice),style=MaterialTheme.typography.bodySmall)
    VisualSkin.entries.forEach{option->
        val c=designColors(option,false)
        val title=stringResource(when(option){VisualSkin.EMERALD->R.string.fp_skin_emerald;VisualSkin.COBALT->R.string.fp_skin_cobalt;VisualSkin.OBSIDIAN->R.string.fp_skin_obsidian})
        OutlinedCard(Modifier.fillMaxWidth()){
            Row(Modifier.fillMaxWidth().selectable(selected=skin==option,role=Role.RadioButton,onClick={onSelect(option)}).testTag("skin-${option.name}").padding(12.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
                Box(Modifier.size(48.dp,36.dp).clip(RoundedCornerShape(10.dp)).background(Brush.linearGradient(listOf(c.primary,c.primaryContainer))))
                Text(title,Modifier.weight(1f));RadioButton(selected=skin==option,onClick=null)
            }
        }
    }
    Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
        Column(Modifier.weight(1f)){Text(stringResource(R.string.fp_motion_title));Text(stringResource(R.string.fp_motion_desc),style=MaterialTheme.typography.bodySmall)}
        Switch(checked=motion,onCheckedChange=onMotion,modifier=Modifier.testTag("motion-toggle"))
    }
}
@Composable internal fun DepthBalanceCard(content:@Composable ColumnScope.()->Unit){
    val shape=RoundedCornerShape(24.dp);val c=MaterialTheme.colorScheme
    Box(Modifier.fillMaxWidth().shadow(6.dp,shape).clip(shape).background(Brush.linearGradient(listOf(c.primaryContainer,c.surface,c.primaryContainer))).border(1.dp,c.primary.copy(alpha=.16f),shape)){
        Column(Modifier.padding(20.dp),verticalArrangement=Arrangement.spacedBy(12.dp),content=content)
    }
}

/** Finite visual transitions only; financial values retain exact current values. */
@Composable internal fun animatedFraction(fraction:Float):Float{
    val motion=LocalMotion.current
    val safe=if(fraction.isFinite())fraction.coerceIn(0f,1f)else 0f
    val result by animateFloatAsState(safe,animationSpec=tween(if(motion)320 else 0),label="financial-progress")
    return result
}
@Composable internal fun WalletArt(size:Dp=72.dp){
    val c=MaterialTheme.colorScheme
    Box(Modifier.size(size),contentAlignment=Alignment.Center){
        Box(Modifier.offset(y=size*(-0.12f)).size(size*0.68f,size*0.49f).graphicsLayer{rotationZ=-12f}
            .shadow(3.dp,RoundedCornerShape(7.dp)).clip(RoundedCornerShape(7.dp))
            .background(Brush.linearGradient(listOf(Color(0xFFB5C6FA),Color(0xFF6377B8)))))
        Box(Modifier.offset(x=size*0.08f,y=size*(-0.10f)).size(size*0.68f,size*0.49f).graphicsLayer{rotationZ=12f}
            .shadow(3.dp,RoundedCornerShape(7.dp)).clip(RoundedCornerShape(7.dp))
            .background(Brush.linearGradient(listOf(Color(0xFFFFE4A3),Color(0xFFD9AE59)))))
        Box(Modifier.offset(y=size*0.10f).size(size*0.92f,size*0.60f).shadow(5.dp,RoundedCornerShape(10.dp))
            .clip(RoundedCornerShape(10.dp)).background(Brush.linearGradient(listOf(c.primary,c.primary.copy(alpha=.80f),c.onPrimaryContainer)))
            .border(1.dp,Color.White.copy(alpha=.28f),RoundedCornerShape(10.dp)))
        Box(Modifier.align(Alignment.CenterEnd).offset(x=size*(-0.01f),y=size*0.10f).size(size*0.34f,size*0.20f)
            .clip(RoundedCornerShape(7.dp)).background(Brush.linearGradient(listOf(c.primaryContainer,c.primary))),contentAlignment=Alignment.Center){
            Box(Modifier.size(size*0.08f).clip(RoundedCornerShape(50)).background(Color(0xFFF7D58B)))
        }
    }
}
@Composable internal fun QuickCategoryPicker(book:com.finpocket.budget.domain.DemoBook,selected:String,options:List<com.finpocket.budget.domain.Category>,onSelect:(String)->Unit){
    var open by remember{mutableStateOf(false)}
    var query by remember{mutableStateOf("")}
    val picked=options.firstOrNull{it.id==selected}
    Text(stringResource(R.string.demo_categories),style=MaterialTheme.typography.labelMedium)
    val quick=options.take(6)
    quick.chunked(3).forEach{row->
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(6.dp)){
            row.forEach{option->
                val active=option.id==selected
                Surface(modifier=Modifier.weight(1f).selectable(selected=active,role=Role.RadioButton,onClick={onSelect(option.id)}).testTag("quick-category-${option.id}"),shape=RoundedCornerShape(12.dp),color=if(active)MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant.copy(alpha=.40f)){
                    Column(Modifier.padding(8.dp).heightIn(min=64.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(4.dp)){
                        CategoryBadge(option.id,34.dp)
                        Text(book.categoryLabel(option.id),style=MaterialTheme.typography.labelMedium,textAlign=TextAlign.Center,maxLines=2,overflow=androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                    }
                }
            }
            repeat(3-row.size){Spacer(Modifier.weight(1f))}
        }
    }
    OutlinedCard(onClick={query="";open=true},modifier=Modifier.fillMaxWidth().testTag("entry-category")){
        Row(Modifier.padding(12.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
            CategoryBadge(picked?.id)
            Text(if(picked!=null)book.categoryLabel(picked.id)else stringResource(R.string.demo_choose),Modifier.weight(1f))
            Text("›",style=MaterialTheme.typography.titleLarge)
        }
    }
    if(open)AlertDialog(onDismissRequest={open=false},title={Text(stringResource(R.string.demo_categories))},text={
        Column(Modifier.heightIn(max=420.dp).verticalScroll(rememberScrollState()),verticalArrangement=Arrangement.spacedBy(8.dp)){
            OutlinedTextField(query,{query=it.take(48)},singleLine=true,label={Text(stringResource(R.string.fp_category_search))},modifier=Modifier.fillMaxWidth())
            val labels=options.map{it to book.categoryLabel(it.id)}.filter{(_,label)->label.contains(query.trim(),true)}
            if(labels.isEmpty())Text(stringResource(R.string.fp_category_empty))
            labels.forEach{(category,label)->
                OutlinedCard(onClick={onSelect(category.id);open=false},modifier=Modifier.fillMaxWidth().testTag("entry-category-${category.id}")){
                    Row(Modifier.padding(10.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
                        CategoryBadge(category.id)
                        Text(label,Modifier.weight(1f))
                        RadioButton(selected=selected==category.id,onClick=null)
                    }
                }
            }
        }
    },confirmButton={TextButton(onClick={open=false}){Text(stringResource(R.string.demo_cancel))}})
}

@Composable internal fun EntryKindIcon(kind:com.finpocket.budget.domain.EntryKind,modifier:Modifier=Modifier){
    val id=when(kind){
        com.finpocket.budget.domain.EntryKind.INCOME->R.drawable.fp_action_income
        com.finpocket.budget.domain.EntryKind.EXPENSE->R.drawable.fp_action_expense
        com.finpocket.budget.domain.EntryKind.TRANSFER->R.drawable.fp_action_transfer
        com.finpocket.budget.domain.EntryKind.REFUND->R.drawable.fp_ic_refund
    }
    Icon(painterResource(id),contentDescription=null,modifier=modifier,tint=if(kind==com.finpocket.budget.domain.EntryKind.EXPENSE)MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary)
}
