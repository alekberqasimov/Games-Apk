package com.finpocket.budget

import android.os.Bundle
import android.content.Context
import android.content.res.Configuration
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import java.util.Locale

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
        setContent {
            var onboarded by remember { mutableStateOf(prefs.getBoolean("onboarded", false)) }
            var theme by remember { mutableStateOf(prefs.getString("theme", "system") ?: "system") }
            var tab by rememberSaveable { mutableIntStateOf(0) }
            val dark = theme == "dark" || (theme == "system" && isSystemInDarkTheme())
            val scheme = if (dark) darkColorScheme(primary = Color(0xFF91D9BC), secondary = Color(0xFFA8CCBD)) else lightColorScheme(primary = Color(0xFF205B47), secondary = Color(0xFF436B59), background = Color(0xFFF5F8F6), surface = Color(0xFFFFFFFF))
            fun selectLanguage(code: String) {
                if (code !in supported) return
                prefs.edit().putString("language", code).apply()
                recreate()
            }
            MaterialTheme(colorScheme = scheme) {
                if (!onboarded) {
                    Scaffold { padding ->
                        Column(Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                            Text(stringResource(R.string.app_name), style = MaterialTheme.typography.headlineLarge)
                            Text(stringResource(R.string.welcome), style = MaterialTheme.typography.titleLarge)
                            Text(stringResource(R.string.choose_language))
                            LanguageButtons(::selectLanguage)
                            Text(stringResource(R.string.preview_notice))
                            Button(onClick = { prefs.edit().putBoolean("onboarded", true).apply(); onboarded = true }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.start)) }
                        }
                    }
                } else {
                    val tabs = listOf(R.string.home, R.string.journal, R.string.goals, R.string.analytics, R.string.settings)
                    val symbols = listOf("⌂", "≡", "◎", "▥", "⚙")
                    Scaffold(
                        bottomBar = {
                            NavigationBar {
                                tabs.forEachIndexed { index, title ->
                                    NavigationBarItem(selected = tab == index, onClick = { tab = index }, icon = { Text(symbols[index]) }, label = { Text(stringResource(title), maxLines = 1, style = MaterialTheme.typography.labelSmall) })
                                }
                            }
                        }
                    ) { padding ->
                        Column(Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(20.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                            Text(stringResource(tabs[tab]), style = MaterialTheme.typography.headlineMedium)
                            Text(stringResource(R.string.preview_notice), style = MaterialTheme.typography.bodySmall)
                            when (tab) {
                                0 -> {
                                    ElevatedCard(Modifier.fillMaxWidth(), colors = CardDefaults.elevatedCardColors(containerColor = MaterialTheme.colorScheme.primaryContainer)) {
                                        Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                            Text(stringResource(R.string.balance))
                                            Text("—", style = MaterialTheme.typography.displaySmall)
                                            Text(stringResource(R.string.no_balance))
                                        }
                                    }
                                    InfoCard(R.string.budget, R.string.budget_empty)
                                    InfoCard(R.string.journal, R.string.journal_empty)
                                    OutlinedButton(onClick = { tab = 2 }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(R.string.goals)) }
                                }
                                1 -> InfoCard(R.string.journal, R.string.journal_empty)
                                2 -> InfoCard(R.string.goals, R.string.goals_empty)
                                3 -> InfoCard(R.string.analytics, R.string.analytics_empty)
                                4 -> {
                                    Text(stringResource(R.string.choose_language), style = MaterialTheme.typography.titleMedium)
                                    LanguageButtons(::selectLanguage)
                                    Text(stringResource(R.string.theme), style = MaterialTheme.typography.titleMedium)
                                    listOf("system" to R.string.system_theme, "light" to R.string.light_theme, "dark" to R.string.dark_theme).forEach { (key, title) ->
                                        Row { RadioButton(selected = theme == key, onClick = { theme = key; prefs.edit().putString("theme", key).apply() }); Text(stringResource(title), Modifier.padding(top = 14.dp)) }
                                    }
                                    InfoCard(R.string.privacy, R.string.privacy_preview)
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

@Composable private fun LanguageButtons(select: (String) -> Unit) {
    listOf("az" to R.string.lang_az, "en" to R.string.lang_en, "ru" to R.string.lang_ru).forEach { (code, label) ->
        OutlinedButton(onClick = { select(code) }, modifier = Modifier.fillMaxWidth()) { Text(stringResource(label)) }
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
