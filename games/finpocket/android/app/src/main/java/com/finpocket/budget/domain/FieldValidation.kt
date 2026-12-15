package com.finpocket.budget.domain

import java.math.BigDecimal
import java.time.LocalDate
import java.time.format.DateTimeParseException

enum class FieldType { TEXT, NUMBER, DATE, BOOLEAN, SELECT, MULTI_SELECT, RATING, DATE_TIME }

object FieldValidation {
    fun options(raw: String): List<String> {
        require(raw.length <= 800)
        val items = raw.split('|').map { it.trim() }
        require(items.size in 2..20)
        require(items.all { it.isNotBlank() && it.length <= 40 && it.none(Char::isISOControl) })
        require(items.distinct().size == items.size)
        return items
    }
    fun normalize(field: DemoField, raw: String): String {
        val value = raw.trim()
        require(value.length <= 160 && value.none(Char::isISOControl))
        if (value.isEmpty()) return ""
        return when(field.type) {
            FieldType.TEXT -> value
            FieldType.NUMBER -> {
                require(value.length <= 24 && value.matches(Regex("-?[0-9]+([.,][0-9]+)?")))
                val n = BigDecimal(value.replace(',', '.'))
                require(n.precision() <= 14 && n.scale() <= 4)
                n.stripTrailingZeros().toPlainString()
            }
            FieldType.DATE -> {
                val date = try { LocalDate.parse(value) } catch (_: DateTimeParseException) { throw IllegalArgumentException("Invalid date") }
                require(date.year in 1900..2100)
                date.toString()
            }
            FieldType.BOOLEAN -> value.also { require(it == "true" || it == "false") }
            FieldType.SELECT -> value.also { require(it in field.options) }
            FieldType.MULTI_SELECT -> {
                val selected=value.split('|')
                require(selected.distinct().size==selected.size && selected.all{it in field.options})
                field.options.filter{it in selected}.joinToString("|").also{require(it.length<=160)}
            }
            FieldType.RATING -> value.also{require(it in listOf("1","2","3","4","5"))}
            FieldType.DATE_TIME -> {
                val time=try{java.time.LocalDateTime.parse(value)}catch(_:DateTimeParseException){throw IllegalArgumentException("Invalid date/time")}
                require(time.year in 1900..2100 && time.second==0 && time.nano==0)
                time.format(java.time.format.DateTimeFormatter.ofPattern("uuuu-MM-dd'T'HH:mm",java.util.Locale.ROOT))
            }
        }
    }
}
enum class AuditAction { CREATE, UPDATE, DELETE }
data class DemoAudit(val action: AuditAction, val entryId: String, val at: java.time.Instant,
                     val before: Entry?, val after: Entry?,
                     val beforeFields: Map<String,String>, val afterFields: Map<String,String>)
