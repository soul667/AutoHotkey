#Requires AutoHotkey v2.0

; ==========================================
; 1. Alt + T: 切换当前窗口的置顶状态
; ==========================================
!t:: {
    WinSetAlwaysOnTop -1, "A"
    
    ; 获取窗口样式，判断现在是置顶还是取消置顶
    ExStyle := WinGetExStyle("A")
    if (ExStyle & 0x8) {
        ToolTip("📌 窗口已置顶 (现在可使用 Alt+滚轮 调节透明度)")
    } else {
        ; 核心体验优化：取消置顶时，强制恢复完全不透明
        WinSetTransparent "Off", "A"
        ToolTip("🔽 取消置顶 (恢复完全不透明)")
    }
    SetTimer(() => ToolTip(), -2000)
}

; ==========================================
; 核心逻辑修改：条件指令 #HotIf
; 只有当激活窗口(A)拥有 WS_EX_TOPMOST(0x8) 属性时，
; 下面的 Alt+滚轮 快捷键才会被触发。
; ==========================================
#HotIf (WinGetExStyle("A") & 0x8)

!WheelUp:: {
    current_trans := WinGetTransparent("A")
    if (current_trans = "") {
        current_trans := 255
    }
    
    new_trans := current_trans + 15
    if (new_trans >= 255) {
        WinSetTransparent "Off", "A"
        ToolTip("💧 透明度: 关闭 (完全清晰)")
    } else {
        WinSetTransparent new_trans, "A"
        ToolTip("💧 透明度: " . Round(new_trans/255*100) . "%")
    }
    SetTimer(() => ToolTip(), -1000)
}

!WheelDown:: {
    current_trans := WinGetTransparent("A")
    if (current_trans = "") {
        current_trans := 255
    }
    
    new_trans := current_trans - 15
    if (new_trans <= 30) {
        new_trans := 30
    }
    
    WinSetTransparent new_trans, "A"
    ToolTip("💧 透明度: " . Round(new_trans/255*100) . "%")
    SetTimer(() => ToolTip(), -1000)
}

#HotIf ; 结束条件判定，恢复默认上下文