package com.finpocket.budget
import org.junit.Assert.*
import org.junit.Test
class CategoryIconCatalogTest {
    @Test fun stableKeysAndFallback(){
        assertEquals(20,CategoryIconCatalog.keys.size)
        assertEquals(20,CategoryIconCatalog.keys.toSet().size)
        assertEquals("food",CategoryIconCatalog.resolve("food",null))
        assertEquals("salary",CategoryIconCatalog.resolve("salary","unknown"))
        assertEquals("other",CategoryIconCatalog.resolve("custom",null))
        CategoryIconCatalog.keys.forEach{assertEquals(it,CategoryIconCatalog.resolve("custom",it))}
    }
}
