#Requires AutoHotkey v2

; ====================================================================
; ===== 全局状态 =====
; ====================================================================
global cheatGui := 0
global activeLauncherGui := 0
global g_launcherLB := 0
global g_launcherItems := []
global g_launcherOpenFunc := 0
global bookmarks := []          ; [{title: "窗口标题", hwnd: 0}, ...]

; ====================================================================
; ===== Cheat Sheet 内容（Ctrl+Alt+H）=====
; ====================================================================
columns := 1
cheatItems := [
    "h / j / k / l          ← ↓ ↑ →",
    "w / b / e              单词跳转",
    "F10                    切换鼠标主键",
    "Alt+T                  切换窗口置顶状态",
    "Alt+滚轮（置顶时）      调节窗口透明度",
    "Ctrl+Alt+H             Cheat Sheet（本面板）",
    "Ctrl+Alt+T             终端面板",
    "Ctrl+Alt+V             VSCode 面板",
    "Ctrl+Alt+A             Antigravity 面板",
    "Ctrl+Alt+B             书签跳转面板",
    "Alt+B                  添加当前窗口为书签",
    "Shift+Alt+C            强制切换中文输入法",
]

MouseConfigPath := A_ScriptDir "\mouse_config.ini"

; ====================================================================
; ===== 通用启动器面板（Terminal / VSCode / Antigravity / 书签 共用）=====
; ====================================================================
; items 格式：[["显示名", 数据], ...]
; openFunc(数据) 在选中后执行
; extraHints: 额外的底部提示文字（可选）

ShowLauncherPanel(titleText, items, openFunc, extraHints := "") {
    global activeLauncherGui, g_launcherLB, g_launcherItems, g_launcherOpenFunc

    ; 再次按下 → 关闭已有面板
    if activeLauncherGui {
        CloseLauncherPanel()
        return
    }

    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    g.BackColor := "1e1e2e"
    activeLauncherGui := g

    ; 保存选择上下文供回调使用
    g_launcherItems := items
    g_launcherOpenFunc := openFunc

    ; 标题
    g.SetFont("s10 cGray", "Segoe UI")
    g.AddText("x16 y12 w340", titleText)
    g.AddText("x0 y34 w380 h1 Background333355")

    ; 列表框
    g.SetFont("s12 c00d4ff", "Segoe UI")
    lb := g.AddListBox("x0 y35 w380 r" items.Length " -HScroll Background111126 c00d4ff")
    g_launcherLB := lb

    displayNames := []
    for item in items
        displayNames.Push("  " item[1] "  ")
    lb.Add(displayNames)
    lb.Choose(1)

    lb.OnEvent("DoubleClick", (*) => ExecuteLauncherSelection())

    ; 提示栏
    hints := "  ↑↓ 选择    Enter 打开    Esc 关闭"
    if extraHints
        hints .= "    " extraHints
    g.SetFont("s9 cGray", "Segoe UI")
    g.AddText("x8 y+4 w364", hints)

    ; 仅面板激活时生效的热键
    HotIfWinActive("ahk_id " g.Hwnd)
    Hotkey("Enter", (*) => ExecuteLauncherSelection())
    Hotkey("Escape", (*) => CloseLauncherPanel())
    HotIf()

    g.OnEvent("Close", (*) => CloseLauncherPanel())
    g.Show("AutoSize Center")
    WinSetTransparent(245, g.Hwnd)
}

ExecuteLauncherSelection() {
    global g_launcherLB, g_launcherItems, g_launcherOpenFunc
    idx := g_launcherLB.Value
    if idx > 0
        g_launcherOpenFunc(g_launcherItems[idx][2])
    CloseLauncherPanel()
}

CloseLauncherPanel() {
    global activeLauncherGui
    if activeLauncherGui {
        activeLauncherGui.Destroy()
        activeLauncherGui := 0
        HotIf()
    }
}

; ====================================================================
; ===== F10: 切换鼠标主键 =====
; ====================================================================
F10:: {
    currentState := DllCall("user32\GetSystemMetrics", "Int", 23)
    DllCall("user32\SwapMouseButton", "Int", !currentState)
    ToolTip(currentState ? "🖱️ 鼠标：正常 (左键为主)" : "🖱️ 鼠标：反转 (右键为主)")
    SetTimer(() => ToolTip(), -2000)
}

; ====================================================================
; ===== Ctrl+Alt+H: Cheat Sheet =====
; ====================================================================
^!h:: {
    global cheatGui, cheatItems, columns
    if cheatGui {
        CloseCheatGui()
        return
    }
    cheatGui := Gui("+AlwaysOnTop -Caption +ToolWindow")
    cheatGui.BackColor := "Black"
    cheatGui.SetFont("s14 cWhite", "Consolas")

    colWidth := 320
    rowHeight := 28
    padding := 20

    for index, text in cheatItems {
        col := Mod(index - 1, columns)
        row := Floor((index - 1) / columns)
        cheatGui.AddText(Format("x{} y{}", padding + col * colWidth, padding + row * rowHeight), text)
    }

    cheatGui.OnEvent("Close", CloseCheatGui)
    cheatGui.Show("AutoSize Center")
    WinSetTransparent(200, cheatGui.Hwnd)
    HotIfWinActive("ahk_id " . cheatGui.Hwnd)
    Hotkey("Escape", CloseCheatGui)
    HotIf()
}

CloseCheatGui(*) {
    global cheatGui
    if cheatGui {
        cheatGui.Destroy()
        cheatGui := 0
        ToolTip()
        HotIf()
    }
}

; ====================================================================
; ===== Ctrl+Alt+T: 终端面板 =====
; ====================================================================
; data 字段：{distro: "发行版名", path: "/起始路径"}
; distro 为空 → 原生 PowerShell；path 为空 → 不指定工作目录

global terminalItems := [
    ["🐧 ~/code  (Ubuntu-24.04)", { distro: "Ubuntu-24.04", path: "/home/axgu/code" }],
    ["🐧 ~       (Ubuntu-24.04)", { distro: "Ubuntu-24.04", path: "" }],
    ["💻 PowerShell (Windows)", { distro: "", path: "" }],
]

^!t:: {
    global terminalItems
    ShowLauncherPanel("⚡  打开终端  —  Ctrl+Alt+T", terminalItems, OpenTerminal)
}

OpenTerminal(cfg) {
    if cfg.distro {
        cdFlag := cfg.path ? " --cd " cfg.path : ""
        Run 'powershell.exe -NoExit -Command "wsl -d ' cfg.distro cdFlag '"'
    } else {
        Run "powershell.exe"
    }
}

; ====================================================================
; ===== Ctrl+Alt+V: VSCode 面板 =====
; ====================================================================
; 在 vscodeItems 里添加你想要快速用 VSCode 打开的目录

global vscodeItems := [
    ["📁 AutoHotkey", "C:\Users\guaoxiang\Documents\AutoHotkey"],
    ["🐧 WSL ~/code", "\\wsl$\Ubuntu-24.04\home\axgu\code"],
    ["🏠 WSL Home", "\\wsl$\Ubuntu-24.04\home\axgu"],
    ["⚙️  WSL ~/.config", "\\wsl$\Ubuntu-24.04\home\axgu\.config"],
    ["📄 WSL .bashrc", "\\wsl$\Ubuntu-24.04\home\axgu\.bashrc"],
    ["🖥️  Windows 用户目录", "C:\Users\guaoxiang"],
]

^!v:: {
    global vscodeItems
    ShowLauncherPanel("⚡  在 VSCode 中打开  —  Ctrl+Alt+V", vscodeItems, OpenInVSCode)
}

OpenInVSCode(path) {
    Run '"C:\Users\guaoxiang\AppData\Local\Programs\Microsoft VS Code\Code.exe" "' path '"'
}

; ====================================================================
; ===== Ctrl+Alt+A: Antigravity 面板 =====
; ====================================================================
; 在 antigravityItems 里添加你想要快速用 Antigravity 打开的目录

global antigravityItems := [
    ["📁 AutoHotkey", "C:\Users\guaoxiang\Documents\AutoHotkey"],
    ["🐧 WSL ~/code", "\\wsl$\Ubuntu-24.04\home\axgu\code"],
    ["🏠 WSL Home", "\\wsl$\Ubuntu-24.04\home\axgu"],
]

^!a:: {
    global antigravityItems
    ShowLauncherPanel("⚡  用 Antigravity 打开  —  Ctrl+Alt+A", antigravityItems, OpenInAntigravity)
}

OpenInAntigravity(path) {
    Run '"C:\Users\guaoxiang\AppData\Local\Programs\Antigravity\Antigravity.exe" "' path '"'
}

; ====================================================================
; ===== Shift+Alt+C: 强制切换到中文输入法（微软拼音）=====
; ====================================================================
+!c:: {
    ; 加载简体中文键盘布局（LCID: 0x0804）
    ; KLF_ACTIVATE (0x1) | KLF_SETFORPROCESS (0x100) = 0x101
    hkl := DllCall("LoadKeyboardLayout", "Str", "00000804", "UInt", 0x00000101, "Ptr")
    if hkl {
        PostMessage(0x50, hkl, 1, , "A")  ; WM_INPUTLANGCHANGEREQUEST → 当前活动窗口
        ToolTip("🀄 已切换至中文输入法")
        SetTimer(() => ToolTip(), -1500)
    }
}

; ====================================================================
; ===== Alt+B: 添加当前窗口书签 / Ctrl+Alt+B: 书签跳转面板 =====
; ====================================================================

; --- Alt+B: 书签当前活动窗口 ---
!b:: {
    global bookmarks

    hwnd := WinGetID("A")
    title := WinGetTitle("ahk_id " hwnd)

    if !title {
        ToolTip("⚠️ 无法获取窗口标题")
        SetTimer(() => ToolTip(), -1500)
        return
    }

    ; 去重：同一 hwnd 已存在则跳过
    for bm in bookmarks {
        if bm.hwnd = hwnd {
            ToolTip("📌 已存在书签：" title)
            SetTimer(() => ToolTip(), -1500)
            return
        }
    }

    bookmarks.Push({ title: title, hwnd: hwnd })
    ToolTip("✅ 已添加书签：" title)
    SetTimer(() => ToolTip(), -1800)
}

; --- Ctrl+Alt+B: 书签跳转面板 ---
^!b:: {
    global bookmarks, activeLauncherGui

    ; 关闭已有面板
    if activeLauncherGui {
        CloseLauncherPanel()
        return
    }

    if bookmarks.Length = 0 {
        ToolTip("📭 暂无书签，请先在目标窗口按 Alt+B 添加")
        SetTimer(() => ToolTip(), -2000)
        return
    }

    ; 构建列表项
    items := []
    for bm in bookmarks
        items.Push([bm.title, bm.hwnd])

    ShowBookmarkPanel(items)
}

ShowBookmarkPanel(items) {
    global activeLauncherGui, g_launcherLB, g_launcherItems, g_launcherOpenFunc, bookmarks

    g := Gui("+AlwaysOnTop -Caption +ToolWindow")
    g.BackColor := "1e1e2e"
    activeLauncherGui := g

    g_launcherItems := items
    g_launcherOpenFunc := ActivateBookmark

    g.SetFont("s10 cGray", "Segoe UI")
    g.AddText("x16 y12 w340", "🔖  书签跳转  —  Ctrl+Alt+B")
    g.AddText("x0 y34 w380 h1 Background333355")

    g.SetFont("s12 c00d4ff", "Segoe UI")
    lb := g.AddListBox("x0 y35 w380 r" items.Length " -HScroll Background111126 c00d4ff")
    g_launcherLB := lb

    displayNames := []
    for item in items
        displayNames.Push("  " item[1] "  ")
    lb.Add(displayNames)
    lb.Choose(1)

    lb.OnEvent("DoubleClick", (*) => ExecuteLauncherSelection())

    g.SetFont("s9 cGray", "Segoe UI")
    g.AddText("x8 y+4 w364", "  ↑↓ 选择    Enter 跳转    Del 删除    Esc 关闭")

    HotIfWinActive("ahk_id " g.Hwnd)
    Hotkey("Enter", (*) => ExecuteLauncherSelection())
    Hotkey("Delete", (*) => DeleteBookmark())
    Hotkey("Escape", (*) => CloseLauncherPanel())
    HotIf()

    g.OnEvent("Close", (*) => CloseLauncherPanel())
    g.Show("AutoSize Center")
    WinSetTransparent(245, g.Hwnd)
}

ActivateBookmark(hwnd) {
    ; 检查窗口是否仍然存在
    if WinExist("ahk_id " hwnd) {
        WinActivate("ahk_id " hwnd)
    } else {
        ; 窗口已关闭，从书签列表中删除
        RemoveBookmarkByHwnd(hwnd)
        ToolTip("⚠️ 窗口已关闭，书签已自动删除")
        SetTimer(() => ToolTip(), -1800)
    }
}

DeleteBookmark() {
    global g_launcherLB, g_launcherItems, bookmarks

    idx := g_launcherLB.Value
    if idx < 1
        return

    hwnd := g_launcherItems[idx][2]
    RemoveBookmarkByHwnd(hwnd)

    ; 刷新面板：关闭重开
    CloseLauncherPanel()

    if bookmarks.Length > 0 {
        items := []
        for bm in bookmarks
            items.Push([bm.title, bm.hwnd])
        ShowBookmarkPanel(items)
    } else {
        ToolTip("📭 书签已全部清空")
        SetTimer(() => ToolTip(), -1500)
    }
}

RemoveBookmarkByHwnd(hwnd) {
    global bookmarks
    newList := []
    for bm in bookmarks
        if bm.hwnd != hwnd
            newList.Push(bm)
    bookmarks := newList
}

; ====================================================================
; ===== Alt+T: 切换窗口置顶 / Alt+滚轮: 调节透明度（仅置顶窗口）=====
; ====================================================================

!t:: {
    WinSetAlwaysOnTop -1, "A"
    ExStyle := WinGetExStyle("A")
    if (ExStyle & 0x8) {
        ToolTip("📌 窗口已置顶 (现在可使用 Alt+滚轮 调节透明度)")
    } else {
        WinSetTransparent "Off", "A"
        ToolTip("🔽 取消置顶 (恢复完全不透明)")
    }
    SetTimer(() => ToolTip(), -2000)
}

; 仅置顶窗口响应 Alt+滚轮
#HotIf (WinGetExStyle("A") & 0x8)

!WheelUp:: {
    current_trans := WinGetTransparent("A")
    if (current_trans = "")
        current_trans := 255
    new_trans := current_trans + 15
    if (new_trans >= 255) {
        WinSetTransparent "Off", "A"
        ToolTip("💧 透明度: 关闭 (完全清晰)")
    } else {
        WinSetTransparent new_trans, "A"
        ToolTip("💧 透明度: " . Round(new_trans / 255 * 100) . "%")
    }
    SetTimer(() => ToolTip(), -1000)
}

!WheelDown:: {
    current_trans := WinGetTransparent("A")
    if (current_trans = "")
        current_trans := 255
    new_trans := Max(current_trans - 15, 30)
    WinSetTransparent new_trans, "A"
    ToolTip("💧 透明度: " . Round(new_trans / 255 * 100) . "%")
    SetTimer(() => ToolTip(), -1000)
}

#HotIf  ; 恢复默认上下文
