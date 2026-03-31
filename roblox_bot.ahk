; ============================================================
;  Roblox Bot - Квадратный маршрут + Детект клевера по шаблону
;  AutoHotkey v1.x
; ============================================================
;
;  КЛАВИШИ:
;    F1  - Квадратный маршрут (вкл/выкл)
;    F2  - Режим поиска клевера (вкл/выкл)
;    F3  - Остановить всё
;    F4  - Сохранить шаблон клевера (навести курсор на клевер в игре!)
;
;  КАК РАБОТАЕТ ФОНОВЫЙ РЕЖИМ:
;    Roblox (Byfron античит) блокирует ControlSend.
;    Скрипт мгновенно активирует окно Roblox → жмёт клавишу →
;    и сразу возвращает фокус на то окно где вы были.
;    Переключение занимает ~50мс, практически незаметно.
;
; ============================================================

#NoEnv
#SingleInstance Force
SetWorkingDir %A_ScriptDir%
SetBatchLines -1
; Делаем Send максимально быстрым и совместимым
SendMode Input

; ============================================================
;  НАСТРОЙКИ — ИЗМЕНЯЙТЕ ПОД СЕБЯ
; ============================================================

; Название окна Roblox (часть заголовка, регистр не важен)
RobloxTitle := "Roblox"

; --- Квадратный маршрут ---
; Миллисекунды бега в каждую сторону. 1000 мс = 1 секунда.
; Уменьшите чтобы сузить квадрат, увеличьте чтобы расширить.
RunTime_Forward  := 2000   ; вперёд  (W)
RunTime_Right    := 2000   ; вправо  (D)
RunTime_Back     := 2000   ; назад   (S)
RunTime_Left     := 2000   ; влево   (A)

; --- Детектор клевера ---
TemplatePath     := A_ScriptDir "\clover_template.png"
TemplateHalfSize := 20     ; половина стороны вырезаемого шаблона в пикселях

; Область поиска на экране (клевер на земле — ищем только нижние 60%)
SearchX1 := Round(A_ScreenWidth  * 0.1)
SearchY1 := Round(A_ScreenHeight * 0.4)
SearchX2 := Round(A_ScreenWidth  * 0.9)
SearchY2 := Round(A_ScreenHeight * 0.95)

; Допуск ImageSearch: 0 = точное совпадение, 50 = нечёткий
ImageVariance := 40

; Мёртвая зона в пикселях — если клевер ближе к центру чем это, подбираем
DeadZone  := 90

; Время одного шага движения к клеверу (мс)
MoveTime  := 200

; Кнопка подбора предмета в Roblox
PickupKey := "e"

; ============================================================
;  ИНИЦИАЛИЗАЦИЯ
; ============================================================
SquareMode := false
CloverMode := false
SquareStep := 1

; ============================================================
;  F1 — Квадратный маршрут вкл/выкл
; ============================================================
F1::
    CloverMode := false
    SetTimer, DoCloverSearch, Off
    SquareMode := !SquareMode
    if (SquareMode) {
        SquareStep := 1
        ToolTip, [BOT] Квадрат ЗАПУЩЕН  F3=стоп
        SetTimer, DoSquareRoute, -50
    } else {
        Gosub, StopAll
    }
return

; ============================================================
;  F2 — Детектор клевера вкл/выкл
; ============================================================
F2::
    if (!FileExist(TemplatePath)) {
        MsgBox, 48, Нет шаблона, Наведите курсор на клевер в игре и нажмите F4!`n`nОжидается файл:`n%TemplatePath%
        return
    }
    SquareMode := false
    SetTimer, DoSquareRoute, Off
    CloverMode := !CloverMode
    if (CloverMode) {
        ToolTip, [BOT] Клевер ЗАПУЩЕН  F3=стоп
        SetTimer, DoCloverSearch, 300
    } else {
        Gosub, StopAll
    }
return

; ============================================================
;  F3 — Стоп
; ============================================================
F3::
    Gosub, StopAll
return

; ============================================================
;  F4 — Сохранить шаблон клевера (курсор должен быть на клевере)
; ============================================================
F4::
    MouseGetPos, mx, my
    tw := TemplateHalfSize * 2
    tx := mx - TemplateHalfSize
    ty := my - TemplateHalfSize

    pToken  := Gdip_Startup()
    pBitmap := Gdip_BitmapFromScreen(tx "|" ty "|" tw "|" tw)
    Gdip_SaveBitmapToFile(pBitmap, TemplatePath)
    Gdip_DisposeImage(pBitmap)
    Gdip_Shutdown(pToken)

    ToolTip, [F4] Шаблон сохранён! (%tw%x%tw% px)`n%TemplatePath%
    Sleep, 2500
    ToolTip
return

; ============================================================
;  Стоп — отпускаем все клавиши и выключаем таймеры
; ============================================================
StopAll:
    SquareMode := false
    CloverMode := false
    SetTimer, DoSquareRoute,  Off
    SetTimer, DoCloverSearch, Off
    ; Активируем Roblox и отпускаем клавиши — на случай если зажата
    if WinExist(RobloxTitle) {
        PrevWin := WinExist("A")
        WinActivate, %RobloxTitle%
        WinWaitActive, %RobloxTitle%,, 1
        Send {w up}{a up}{s up}{d up}
    }
    ToolTip
return

; ============================================================
;  Вспомогательная функция — активировать Roblox, выполнить
;  действие, вернуть фокус обратно
; ============================================================
RobloxSend(keys) {
    global RobloxTitle
    ; Запоминаем текущее активное окно
    WinGetTitle, prevTitle, A
    ; Активируем Roblox
    if !WinActive(RobloxTitle) {
        WinActivate, %RobloxTitle%
        WinWaitActive, %RobloxTitle%,, 1
    }
    ; Отправляем клавишу
    Send %keys%
    ; Возвращаем фокус если до этого было другое окно
    if (prevTitle != "" && !InStr(prevTitle, "Roblox")) {
        WinActivate, %prevTitle%
    }
}

; ============================================================
;  Квадратный маршрут
; ============================================================
DoSquareRoute:
    if (!SquareMode) {
        SetTimer, DoSquareRoute, Off
        return
    }

    if      (SquareStep = 1) { key := "w", dur := RunTime_Forward, label := "Вперёд W" }
    else if (SquareStep = 2) { key := "d", dur := RunTime_Right,   label := "Вправо D" }
    else if (SquareStep = 3) { key := "s", dur := RunTime_Back,    label := "Назад  S" }
    else                     { key := "a", dur := RunTime_Left,    label := "Влево  A" }

    ToolTip, [BOT] Квадрат | Шаг %SquareStep%/4: %label%`nВремя: %dur% мс  |  F3=стоп

    ; Активируем Roblox, жмём клавишу, ждём, отпускаем
    WinActivate, %RobloxTitle%
    WinWaitActive, %RobloxTitle%,, 2
    Send {%key% down}
    Sleep %dur%
    Send {%key% up}

    SquareStep := (SquareStep >= 4) ? 1 : SquareStep + 1

    if (SquareMode)
        SetTimer, DoSquareRoute, -10
return

; ============================================================
;  Детектор клевера — ImageSearch по шаблону PNG
; ============================================================
DoCloverSearch:
    if (!CloverMode) {
        SetTimer, DoCloverSearch, Off
        return
    }

    ImageSearch, FoundX, FoundY
        , %SearchX1%, %SearchY1%, %SearchX2%, %SearchY2%
        , *%ImageVariance% %TemplatePath%

    if (ErrorLevel = 0) {
        ToolTip, [BOT] Клевер найден @ %FoundX%`,%FoundY% — иду!
        Gosub, MoveToClover
    } else {
        ToolTip, [BOT] Ищу клевер...`nОбласть: (%SearchX1%`,%SearchY1%)→(%SearchX2%`,%SearchY2%)
    }
return

; ============================================================
;  Движение к клеверу
; ============================================================
MoveToClover:
    CenterX := A_ScreenWidth  / 2
    CenterY := A_ScreenHeight / 2
    DX := FoundX - CenterX
    DY := FoundY - CenterY

    ; Активируем Roblox один раз перед движением
    WinActivate, %RobloxTitle%
    WinWaitActive, %RobloxTitle%,, 2

    if (Abs(DX) > DeadZone or Abs(DY) > DeadZone) {

        ; Горизонталь
        if (DX > DeadZone) {
            Send {d down}
            Sleep %MoveTime%
            Send {d up}
        } else if (DX < -DeadZone) {
            Send {a down}
            Sleep %MoveTime%
            Send {a up}
        }

        ; Вертикаль
        if (DY < -DeadZone) {
            Send {w down}
            Sleep %MoveTime%
            Send {w up}
        } else if (DY > DeadZone) {
            Send {s down}
            Sleep %MoveTime%
            Send {s up}
        }

    } else {
        ; Клевер в центре — подбираем
        Send {%PickupKey%}
        ToolTip, [BOT] Клевер подобран!
        Sleep 900
    }
return

; ============================================================
;  GDI+ для F4 — AHK v1 совместимая версия
; ============================================================
Gdip_Startup() {
    if !DllCall("GetModuleHandle", "Str", "gdiplus", "UPtr")
        DllCall("LoadLibrary", "Str", "gdiplus")
    VarSetCapacity(si, 24, 0)
    NumPut(1, si, 0, "UInt")
    DllCall("gdiplus\GdiplusStartup", "UPtr*", pToken, "UPtr", &si, "UPtr", 0)
    return pToken
}

Gdip_Shutdown(pToken) {
    DllCall("gdiplus\GdiplusShutdown", "UPtr", pToken)
}

Gdip_BitmapFromScreen(Rect) {
    parts := StrSplit(Rect, "|")
    x := parts[1], y := parts[2], w := parts[3], h := parts[4]
    hDC  := DllCall("GetDC",                  "UPtr", 0,   "UPtr")
    hMDC := DllCall("CreateCompatibleDC",     "UPtr", hDC, "UPtr")
    hBM  := DllCall("CreateCompatibleBitmap", "UPtr", hDC, "Int", w, "Int", h, "UPtr")
    DllCall("SelectObject", "UPtr", hMDC, "UPtr", hBM)
    DllCall("BitBlt"
        , "UPtr", hMDC, "Int", 0, "Int", 0, "Int", w, "Int", h
        , "UPtr", hDC,  "Int", x, "Int", y, "UInt", 0x00CC0020)
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "UPtr", hBM, "UPtr", 0, "UPtr*", pBitmap)
    DllCall("DeleteObject", "UPtr", hBM)
    DllCall("DeleteDC",     "UPtr", hMDC)
    DllCall("ReleaseDC",    "UPtr", 0, "UPtr", hDC)
    return pBitmap
}

Gdip_SaveBitmapToFile(pBitmap, sFile) {
    VarSetCapacity(pCodec, 16, 0)
    DllCall("ole32\CLSIDFromString"
        , "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}"
        , "UPtr", &pCodec)
    DllCall("gdiplus\GdipSaveImageToFile"
        , "UPtr", pBitmap
        , "WStr", sFile
        , "UPtr", &pCodec
        , "UPtr", 0)
}

Gdip_DisposeImage(pBitmap) {
    DllCall("gdiplus\GdipDisposeImage", "UPtr", pBitmap)
}
