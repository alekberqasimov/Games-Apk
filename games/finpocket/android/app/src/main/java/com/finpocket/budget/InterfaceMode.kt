package com.finpocket.budget

/** Presentation preferences only. Stable keys; never influence journal or financial rules. */
internal enum class InterfaceMode(val key:String,val navigationOrder:List<Int>) {
    EMERALD("emerald",listOf(0,1,2,3,4)),
    INTELLIGENCE("intelligence",listOf(0,3,1,2,4)),
    LIFESTYLE("lifestyle",listOf(0,2,3,1,4)),
    MINIMAL("minimal",listOf(0,1,3,2,4));
    companion object {
        fun restore(key:String?):InterfaceMode=entries.firstOrNull{it.key==key} ?: EMERALD
    }
}
