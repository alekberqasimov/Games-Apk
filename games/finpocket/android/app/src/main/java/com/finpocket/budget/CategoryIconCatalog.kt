package com.finpocket.budget
internal object CategoryIconCatalog {
    val keys=listOf("food","shopping","transport","home","salary","health","travel","education","bills","gift","entertainment","coffee","sport","fuel","savings","investment","technology","clothes","refund","other")
    fun resolve(id:String,key:String?):String=key?.takeIf{it in keys}?:when(id){"food"->"food";"salary"->"salary";else->"other"}
}
