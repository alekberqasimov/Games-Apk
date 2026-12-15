package com.finpocket.budget

import android.os.Bundle
import android.content.Context
import android.content.res.Configuration
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.Alignment
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import java.util.Locale
import com.finpocket.budget.domain.DemoBook
import com.finpocket.budget.domain.EntryKind
import com.finpocket.budget.domain.JournalCommand
import com.finpocket.budget.domain.JournalWriteOutcome
import com.finpocket.budget.domain.applyTo
import com.finpocket.budget.domain.isPristine
import com.finpocket.budget.domain.PlanningBook
import com.finpocket.budget.domain.PlanningCommand
import com.finpocket.budget.domain.FinanceSnapshot
import com.finpocket.budget.domain.GoalWalletCommand
import com.finpocket.budget.domain.CalendarSnapshot
import com.finpocket.budget.domain.CalendarCommand
import com.finpocket.budget.domain.applyPreview
import com.finpocket.budget.domain.boundedFinanceDay
import java.time.LocalDate

private const val PREFS = "appearance"
private val supported = setOf("az", "en", "ru")

class MainActivity : ComponentActivity() {
    override fun attachBaseContext(newBase: Context) {
        val stored = newBase.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("language", null)
        val device = newBase.resources.configuration.locales[0].language
        val language = stored?.takeIf { it in supported } ?: device.takeIf { it in supported } ?: "az"
        val config = Configuration(newBase.resources.configuration)
        config.setLocale(Locale.forLanguageTag(language))
        super.attachBaseContext(newBase.createConfigurationContext(config))
    }
    @OptIn(ExperimentalComposeUiApi::class)
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val persistent=BuildConfig.PERSISTENT_PREVIEW && packageName==BuildConfig.APPLICATION_ID
        val endUser=BuildConfig.END_USER_UI
        val acceptanceSemantics=if(BuildConfig.APPLICATION_ID.endsWith(".uat")) Modifier.semantics { testTagsAsResourceId=true } else Modifier
        check(!endUser || persistent)
        if(endUser && android.os.Build.VERSION.SDK_INT>=33) setRecentsScreenshotEnabled(false)
        setContent {
            var onboarded by remember { mutableStateOf(prefs.getBoolean("onboarded", false)) }
            var theme by remember { mutableStateOf(prefs.getString("theme", "system") ?: "system") }
            var skin by remember { mutableStateOf(VisualSkin.restore(prefs.getString("visual_skin",null))) }
            var motion by remember { mutableStateOf(prefs.getBoolean("motion",true)) }
            val categoryIcons=remember { CategoryIconPreferences(getSharedPreferences("category_icon_appearance",Context.MODE_PRIVATE)) }
            var layout by remember { mutableStateOf(InterfaceMode.restore(prefs.getString("interface_mode", null))) }
            var tab by rememberSaveable { mutableIntStateOf(0) }
            var preview by remember { mutableStateOf(CalendarSnapshot(FinanceSnapshot(DemoBook(),PlanningBook()))) }
            var calendarMode by rememberSaveable { mutableIntStateOf(0) }
            var calendarEpoch by rememberSaveable { mutableStateOf(boundedFinanceDay(LocalDate.now()).toEpochDay()) }
            var budgetOpen by rememberSaveable { mutableStateOf(false) }
            val session=if(persistent) SyntheticJournalSession.state else null
            val currentCalendar=if(persistent) (session as? SyntheticJournalSession.State.Ready)?.calendar else preview
            val currentFinance=currentCalendar?.finance
            BackHandler(enabled=tab==0 && budgetOpen) { budgetOpen=false }
            LaunchedEffect(onboarded) {
                if(persistent && onboarded && SyntheticJournalSession.state==SyntheticJournalSession.State.Idle) {
                    SyntheticJournalSession.load(applicationContext)
                }
            }
            var journalStart by remember { mutableStateOf<EntryKind?>(null) }
            var journalSection by rememberSaveable{mutableIntStateOf(0)}
            var entryRequest by remember{mutableIntStateOf(0)}
            fun openEntry(kind:EntryKind){budgetOpen=false;journalSection=0;journalStart=kind;entryRequest++;tab=1}
            fun applyCommand(command:JournalCommand) {
                if(persistent) SyntheticJournalSession.submit(applicationContext,command)
                else preview=preview.applyPreview(command)
                journalStart=null
            }
            fun applyConfirmedJournal(command:JournalCommand,complete:(JournalWriteOutcome)->Unit){
                if(persistent) SyntheticJournalSession.submitJournalConfirmed(applicationContext,command){outcome->
                    if(outcome==JournalWriteOutcome.COMMITTED)journalStart=null
                    complete(outcome)
                }else{
                    preview=preview.applyPreview(command)
                    journalStart=null
                    complete(JournalWriteOutcome.COMMITTED)
                }
            }
            fun applyPlan(command:PlanningCommand) {
                if(persistent) SyntheticJournalSession.submit(applicationContext,command)
                else preview=preview.applyPreview(command)
            }
            fun applyLinkedGoal(command:GoalWalletCommand) {
                if(persistent) SyntheticJournalSession.submit(applicationContext,command)
                else preview=preview.applyPreview(command)
            }
            fun applyCalendar(command:CalendarCommand) {
                if(persistent) SyntheticJournalSession.submit(applicationContext,command)
                else preview=preview.applyPreview(command)
            }
            val dark = theme == "dark" || (theme == "system" && isSystemInDarkTheme())
            val scheme=designColors(skin,dark)
            fun selectLanguage(code: String) {
                if (code !in supported) return
                prefs.edit().putString("language", code).apply()
                recreate()
            }
            CompositionLocalProvider(LocalCategoryIcons provides categoryIcons,LocalMotion provides motion) {
            MaterialTheme(colorScheme = scheme, shapes = Shapes(small = RoundedCornerShape(12.dp), medium = RoundedCornerShape(18.dp), large = RoundedCornerShape(24.dp), extraLarge = RoundedCornerShape(32.dp))) {
                if (!onboarded) {
                    Scaffold(modifier=acceptanceSemantics) { padding ->
                        Column(Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                            Surface(color = MaterialTheme.colorScheme.primary, shape = RoundedCornerShape(24.dp)) { Column(Modifier.fillMaxWidth().padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                                Icon(painterResource(R.drawable.nav_wallet),contentDescription=null,tint=MaterialTheme.colorScheme.onPrimary,modifier=Modifier.size(42.dp))
                                Text(stringResource(R.string.app_name), color=MaterialTheme.colorScheme.onPrimary, style = MaterialTheme.typography.headlineLarge, fontWeight=FontWeight.Bold)
                                Text(stringResource(R.string.welcome), color=MaterialTheme.colorScheme.onPrimary, style = MaterialTheme.typography.titleLarge)
                            } }
                            Text(stringResource(R.string.choose_language))
                            LanguageButtons(::selectLanguage)
                            Text(stringResource(if(endUser)R.string.rc_onboarding_notice else R.string.preview_notice))
                            Button(onClick = { prefs.edit().putBoolean("onboarded", true).apply(); onboarded = true }, modifier = Modifier.fillMaxWidth().testTag("rc-start")) { Text(stringResource(R.string.start)) }
                        }
                    }
                } else if(currentCalendar==null || currentFinance==null) {
                    Scaffold(modifier=acceptanceSemantics) { padding ->
                        Column(Modifier.fillMaxSize().padding(padding).padding(24.dp),verticalArrangement=Arrangement.spacedBy(16.dp)) {
                            Text(stringResource(R.string.app_name),style=MaterialTheme.typography.headlineMedium)
                            if(!endUser) Text(stringResource(R.string.persistent_notice))
                            if(session==SyntheticJournalSession.State.Failed) {
                                Text(stringResource(R.string.storage_failure),modifier=Modifier.testTag("storage-failed"),color=MaterialTheme.colorScheme.error)
                                Button(onClick={SyntheticJournalSession.load(applicationContext)},modifier=Modifier.testTag("storage-reload")) { Text(stringResource(R.string.storage_reload)) }
                            } else {
                                CircularProgressIndicator()
                                Text(stringResource(R.string.storage_busy))
                            }
                        }
                    }
                } else {
                    val book=currentFinance.journal
                    val categoryIds=book.categories.map{it.id}.toSet()
                    LaunchedEffect(categoryIds){categoryIcons.retain(categoryIds)}
                    val planning=currentFinance.planner
                    val tabs = listOf(R.string.home, R.string.journal, R.string.goals, R.string.analytics, R.string.settings)
                    val symbols = listOf(R.drawable.nav_home, R.drawable.nav_journal, R.drawable.nav_goals, R.drawable.nav_analytics, R.drawable.nav_settings)
                    val openSection:(Int)->Unit={ index -> budgetOpen=false; journalStart=null; journalSection=0; tab=index; if(index==3) calendarMode=if(layout==InterfaceMode.INTELLIGENCE)1 else 0 }
                    Scaffold(
                        modifier=acceptanceSemantics,
                        bottomBar = {
                            NavigationBar(containerColor=MaterialTheme.colorScheme.surface, tonalElevation=0.dp) {
                                layout.navigationOrder.forEach { index ->
                                    NavigationBarItem(modifier=Modifier.testTag("nav-$index"),selected = tab == index, onClick = { openSection(index) }, icon = { Icon(painterResource(symbols[index]),contentDescription=null,modifier=Modifier.size(24.dp)) }, label = { Text(stringResource(tabs[index]), maxLines = 2, style = MaterialTheme.typography.labelSmall) })
                                }
                            }
                        }
                    ) { padding ->
                        key(tab,budgetOpen,if(tab==4)InterfaceMode.EMERALD else layout) {
                        Column(Modifier.fillMaxSize().padding(padding).testTag("journal-ready").verticalScroll(rememberScrollState()).padding(horizontal=if(layout==InterfaceMode.MINIMAL)14.dp else 18.dp,vertical=14.dp), verticalArrangement = Arrangement.spacedBy(if(layout==InterfaceMode.MINIMAL)8.dp else 16.dp)) {
                            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
                                Column(Modifier.weight(1f)) {
                                    Text(stringResource(R.string.app_name),style=MaterialTheme.typography.labelLarge,color=MaterialTheme.colorScheme.primary)
                                    Text(stringResource(if(tab==0&&budgetOpen)R.string.budget else tabs[tab]), modifier=if(tab==0&&!budgetOpen)Modifier.testTag("layout-home-${layout.key}") else Modifier, style = MaterialTheme.typography.headlineMedium,fontWeight=FontWeight.SemiBold)
                                }
                                if(tab!=4) FilledTonalIconButton(onClick={openEntry(EntryKind.EXPENSE)},modifier=Modifier.size(48.dp).testTag("global-add-entry")){
                                    Icon(painterResource(R.drawable.fp_action_add),contentDescription=stringResource(R.string.demo_add_entry))
                                }
                                if(!endUser) Surface(shape=RoundedCornerShape(12.dp),color=MaterialTheme.colorScheme.secondaryContainer) { Text(stringResource(R.string.preview_badge),Modifier.padding(horizontal=10.dp,vertical=6.dp),style=MaterialTheme.typography.labelSmall) }
                            }
                            if(!endUser) Text(stringResource(R.string.preview_notice), style = MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
                            when (tab) {
                                0 -> if(budgetOpen) {
                                    TextButton(onClick={budgetOpen=false}){Text(stringResource(R.string.home))}
                                    BudgetPlanner(book,planning,persistent,::applyPlan)
                                }else if(layout!=InterfaceMode.EMERALD){
                                    AdaptiveFinanceHome(currentCalendar,layout,
                                        onQuick=::openEntry,onJournal={openSection(1)},onBudget={budgetOpen=true},
                                        onGoals={openSection(2)},onReports={calendarMode=1;tab=3},onCalendar={calendarMode=0;tab=3},
                                        onSample=if(!endUser && book.isPristine()){{applyCommand(JournalCommand.LoadSample())}}else null)
                                }else{
                                    OutlinedCard(onClick={budgetOpen=true},modifier=Modifier.fillMaxWidth().testTag("home-budget")) {
                                        Row(Modifier.padding(16.dp),verticalAlignment=Alignment.CenterVertically) {
                                            Column(Modifier.weight(1f)) {
                                                Text(stringResource(R.string.budget),style=MaterialTheme.typography.titleLarge,fontWeight=FontWeight.SemiBold)
                                                Text(stringResource(R.string.budget_count,planning.budgets.size),style=MaterialTheme.typography.bodySmall)
                                            }
                                            Text("›",style=MaterialTheme.typography.headlineMedium)
                                        }
                                    }
                                    PocketDashboard(book,onJournal={openSection(1)},onQuick=::openEntry,onSample=if(!endUser && book.isPristine()){{applyCommand(JournalCommand.LoadSample())}}else null,onAccounts={journalStart=null;journalSection=1;tab=1})
                                    OutlinedButton(onClick={tab=2},modifier=Modifier.fillMaxWidth()){Text(stringResource(R.string.goals))}
                                    OutlinedButton(onClick={calendarMode=0;tab=3},modifier=Modifier.fillMaxWidth().testTag("home-calendar")){Text(stringResource(R.string.fp_cal_calendar))}
                                }
                                1 -> key(entryRequest){DemoJournal(book,initialKind=journalStart,initialSection=journalSection,persistent=persistent,reserveIds=currentFinance.reserveIds,linkedEntryIds=currentFinance.linkedEntryIds,scheduledEntryIds=currentCalendar.scheduledEntryIds,confirmedUpdate=::applyConfirmedJournal,update=::applyCommand)}
                                2 -> GoalPlanner(currentFinance,persistent,::applyPlan,::applyLinkedGoal)
                                3 -> FinanceCalendarScreen(currentCalendar,calendarMode,{calendarMode=it},
                                    boundedFinanceDay(LocalDate.ofEpochDay(calendarEpoch)),{calendarEpoch=it.toEpochDay()},::applyCalendar)
                                4 -> {
                                    InterfaceModeSettings(layout) { next ->
                                        layout=next
                                        prefs.edit().putString("interface_mode",next.key).apply()
                                    }
                                    VisualSkinSettings(skin,{next->skin=next;prefs.edit().putString("visual_skin",next.name).apply()},motion,{next->motion=next;prefs.edit().putBoolean("motion",next).apply()})
                                    Text(stringResource(R.string.choose_language), style = MaterialTheme.typography.titleMedium)
                                    LanguageButtons(::selectLanguage)
                                    Text(stringResource(R.string.theme), style = MaterialTheme.typography.titleMedium)
                                    listOf("system" to R.string.system_theme, "light" to R.string.light_theme, "dark" to R.string.dark_theme).forEach { (key, title) ->
                                        Row { RadioButton(selected = theme == key, onClick = { theme = key; prefs.edit().putString("theme", key).apply() }); Text(stringResource(title), Modifier.padding(top = 14.dp)) }
                                    }
                                    InfoCard(R.string.privacy, if(endUser)R.string.rc_privacy else if(persistent) R.string.persistent_privacy else R.string.privacy_preview)
                                    if(endUser) InfoCard(R.string.rc_test_title,R.string.rc_onboarding_notice)
                                    Text(stringResource(R.string.version), style = MaterialTheme.typography.bodySmall)
                                }
                            }
                        }
                        }
                    }
                }
                if(persistent && SyntheticJournalSession.journalWriteInFlight){
                    AlertDialog(onDismissRequest={},properties=androidx.compose.ui.window.DialogProperties(dismissOnBackPress=false,dismissOnClickOutside=false),
                        title={Text(stringResource(R.string.fp_write_pending))},
                        text={Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){CircularProgressIndicator(Modifier.size(28.dp));Text(stringResource(R.string.fp_write_wait))}},
                        confirmButton={})
                }
            }
        }
        }
    }
}

@Composable private fun LanguageButtons(select: (String) -> Unit) {
    listOf("az" to R.string.lang_az, "en" to R.string.lang_en, "ru" to R.string.lang_ru).forEach { (code, label) ->
        OutlinedButton(onClick = { select(code) }, modifier = Modifier.fillMaxWidth().testTag("lang-$code")) { Text(stringResource(label)) }
    }
}

@Composable private fun InfoCard(title: Int, body: Int) {
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(stringResource(title), style = MaterialTheme.typography.titleMedium)
            Text(stringResource(body))
        }
    }
}
