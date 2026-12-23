package com.finpocket.budget

import org.junit.Assert.*
import org.junit.Test

class InterfaceModeTest {
    @Test fun stableKeysAndNavigation(){
        assertEquals(InterfaceMode.EMERALD,InterfaceMode.restore(null))
        assertEquals(InterfaceMode.EMERALD,InterfaceMode.restore("unknown"))
        assertEquals(4,InterfaceMode.entries.map{it.key}.distinct().size)
        assertEquals(4,InterfaceMode.entries.map{it.navigationOrder}.distinct().size)
        InterfaceMode.entries.forEach{mode->
            assertEquals(mode,InterfaceMode.restore(mode.key))
            assertEquals(listOf(0,1,2,3,4),mode.navigationOrder.sorted())
            assertEquals(0,mode.navigationOrder.first())
            assertEquals(4,mode.navigationOrder.last())
        }
    }
}
