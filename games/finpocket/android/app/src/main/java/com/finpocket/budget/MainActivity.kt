package com.finpocket.budget

import android.os.Bundle
import android.content.Context
import android.content.res.Configuration
import androidx.activity.ComponentActivity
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import java.util.Locale
import com.finpocket.budget.domain.DemoBook
import com.finpocket.budget.domain.EntryKind
import com.finpocket.budget.domain.JournalCommand
import com.finpocket.budget.domain.applyTo
import com.finpocket.budget.domain.isPristine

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
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val persistent=BuildConfig.PERSISTENT_PREVIEW && packageName=="com.finpocket.budget.test"
        setContent {
            var onboarded by remember { mutableStateOf(prefs.getBoolean("onboarded", false)) }
            var theme by remember { mutableStateOf(prefs.getString("theme", "system") ?: "system") }
            var tab by rememberSaveable { mutableIntStateOf(0) }
            var demo by remember { mutableStateOf(DemoBook()) }
            val session=if(persistent) SyntheticJournalSession.state else null
            val currentBook=if(persistent) (session as? SyntheticJournalSession.State.Ready)?.book else demo
            LaunchedEffect(onboarded) {
                if(persistent && onboarded && SyntheticJournalSession.state==SyntheticJournalSession.State.Idle) {
                    SyntheticJournalSession.load(applicationContext)
                }
            }
            var journalStart by remember { mutableStateOf<EntryKind?>(null) }
            fun applyCommand(command:JournalCommand) {
                if(persistent) SyntheticJournalSession.submit(applicationContext,command)
                else demo=command.applyTo(demo)
                journalStart=null
            }
            val dark = theme == "dark" || (theme == "system" && isSystemInDarkTheme())
            val scheme = if (dark) darkColorScheme(primary = Color(0xFF9DDDBE), primaryContainer = Color(0xFF214D3D), background = Color(0xFF101815), surface = Color(0xFF19231F), surfaceVariant = Color(0xFF2A3932), secondaryContainer = Color(0xFF30483C)) else lightColorScheme(primary = Color(0xFF185B43), primaryContainer = Color(0xFFD9F2E3), background = Color(0xFFF4F6F3), surface = Color.White, surfaceVariant = Color(0xFFE5EBE6), secondaryContainer = Color(0xFFDFEDE3), onBackground = Color(0xFF192720), onSurface = Color(0xFF192720))
            fun selectLanguage(code: String) {
                if (code !in supported) return
                prefs.edit().putString("language", code).apply()
                recreate()
            }
            MaterialTheme(colorScheme = scheme, shapes = Shapes(small = RoundedCornerShape(12.dp), medium = RoundedCornerShape(18.dp), large = RoundedCornerShape(24.dp), extraLarge = RoundedCornerShape(32.dp))) {
                if (!onboarded) {
                    Scaffold { padding ->
                        Column(Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                            Surface(color = MaterialTheme.colorScheme.primary, shape = RoundedCornerShape(24.dp)) { Column(Modifier.fillMaxWidth().padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                                Icon(painterResource(R.drawable.nav_wallet),contentDescription=null,tint=MaterialTheme.colorScheme.onPrimary,modifier=Modifier.size(42.dp))
                                Text(stringResource(R.string.app_name), color=MaterialTheme.colorScheme.onPrimary, style = MaterialTheme.typography.headlineLarge, fontWeight=FontWeight.Bold)
                                Text(stringResource(R.string.welcome), color=MaterialTheme.colorScheme.onPrimary, style = MaterialTheme.typography.titleLarge)
                            } }
                            Text(stringResource(R.string.choose_language))
                            LanguageButtons(::selectLanguage)
                            Text(stringResource(R.string.preview_notice))
                            Button(onClick = { prefs.edit().putBoolean("onboarded", true).apply(); onboarded = true }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.start)) }
                        }
                    }
                } else if(currentBook==null) {
                    Scaffold { padding ->
                        Column(Modifier.fillMaxSize().padding(padding).padding(24.dp),verticalArrangement=Arrangement.spacedBy(16.dp)) {
                            Text(stringResource(R.string.app_name),style=MaterialTheme.typography.headlineMedium)
                            Text(stringResource(R.string.persistent_notice))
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
                    val book=currentBook
                    val tabs = listOf(R.string.home, R.string.journal, R.string.goals, R.string.analytics, R.string.settings)
                    val symbols = listOf(R.drawable.nav_home, R.drawable.nav_journal, R.drawable.nav_goals, R.drawable.nav_analytics, R.drawable.nav_settings)
                    Scaffold(
                        bottomBar = {
                            NavigationBar(containerColor=MaterialTheme.colorScheme.surface, tonalElevation=0.dp) {
                                tabs.forEachIndexed { index, title ->
                                    NavigationBarItem(modifier=Modifier.testTag("nav-$index"),selected = tab == index, onClick = { journalStart = null; tab = index }, icon = { Icon(painterResource(symbols[index]),contentDescription=null,modifier=Modifier.size(24.dp)) }, label = { Text(stringResource(title), maxLines = 1, style = MaterialTheme.typography.labelSmall) })
                                }
                            }
                        }
                    ) { padding ->
                        key(tab) {
                        Column(Modifier.fillMaxSize().padding(padding).testTag("journal-ready").verticalScroll(rememberScrollState()).padding(horizontal=18.dp,vertical=14.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
                                Column(Modifier.weight(1f)) {
                                    Text(stringResource(R.string.app_name),style=MaterialTheme.typography.labelLarge,color=MaterialTheme.colorScheme.primary)
                                    Text(stringResource(tabs[tab]), style = MaterialTheme.typography.headlineMedium,fontWeight=FontWeight.SemiBold)
                                }
                                Surface(shape=RoundedCornerShape(12.dp),color=MaterialTheme.colorScheme.secondaryContainer) { Text(stringResource(R.string.preview_badge),Modifier.padding(horizontal=10.dp,vertical=6.dp),style=MaterialTheme.typography.labelSmall) }
                            }
                            Text(stringResource(R.string.preview_notice), style = MaterialTheme.typography.bodySmall,color=MaterialTheme.colorScheme.onSurfaceVariant)
                            when (tab) {
                                0 -> {
                                    PocketDashboard(book, onJournal = { journalStart=null;tab=1 }, onQuick = { journalStart=it;tab=1 }, onSample = if(book.isPristine()) { { applyCommand(JournalCommand.LoadSample()) } } else null)
                                    InfoCard(R.string.budget, R.string.budget_empty)
                                    OutlinedButton(onClick = { tab = 2 }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.goals)) }
                                }
                                1 -> DemoJournal(book,initialKind=journalStart,persistent=persistent,update=::applyCommand)
                                2 -> InfoCard(R.string.goals, R.string.goals_empty)
                                3 -> PocketDashboard(book,onJournal={journalStart=null;tab=1},onQuick={journalStart=it;tab=1},analyticsOnly=true)
                                4 -> {
                                    Text(stringResource(R.string.choose_language), style = MaterialTheme.typography.titleMedium)
                                    LanguageButtons(::selectLanguage)
                                    Text(stringResource(R.string.theme), style = MaterialTheme.typography.titleMedium)
                                    listOf("system" to R.string.system_theme, "light" to R.string.light_theme, "dark" to R.string.dark_theme).forEach { (key, title) ->
                                        Row { RadioButton(selected = theme == key, onClick = { theme = key; prefs.edit().putString("theme", key).apply() }); Text(stringResource(title), Modifier.padding(top = 14.dp)) }
                                    }
                                    InfoCard(R.string.privacy, if(persistent) R.string.persistent_privacy else R.string.privacy_preview)
                                    Text(stringResource(R.string.version), style = MaterialTheme.typography.bodySmall)
                                }
                            }
                        }
                        }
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
