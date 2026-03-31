; ============================================================
;  Roblox Bot - Квадрат + Змейка + Детект клевера по шаблону
;  AutoHotkey v1.x
; ============================================================
;
;  КЛАВИШИ:
;    F1  - Квадратный маршрут (вкл/выкл)
;    F2  - Режим поиска клевера (вкл/выкл)
;    F3  - Остановить всё
;    F4  - Сохранить шаблон клевера (навести курсор на клевер в игре!)
;    F5  - Маршрут ЗМЕЙКА (вкл/выкл) — покрывает всю площадь рядами
;
;  ЗМЕЙКА — как работает:
;    Персонаж проходит площадь рядами как газонокосилка:
;    → → → → (вперёд RunTime_Snake_Row мс)
;    ↓        (вправо RunTime_Snake_Step мс — смещение на ряд)
;    ← ← ← ← (назад RunTime_Snake_Row мс)
;    ↓        (вправо RunTime_Snake_Step мс)
;    → → → → ...и т.д. Snake_Rows раз, потом возврат и повтор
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

; --- Квадратный маршрут (F1) ---
; Миллисекунды бега в каждую сторону. 1000 мс = 1 секунда.
; Уменьшите чтобы сузить квадрат, увеличьте чтобы расширить.
RunTime_Forward  := 2000   ; вперёд  (W)
RunTime_Right    := 2000   ; вправо  (D)
RunTime_Back     := 2000   ; назад   (S)
RunTime_Left     := 2000   ; влево   (A)

; --- Маршрут змейка (F5) ---
; Змейка покрывает всю площадь рядами — не пропускает центр.
;
; Snake_Row   — длина одного ряда (мс). Чем больше, тем длиннее ряд.
; Snake_Step  — ширина шага между рядами (мс). Чем больше, тем реже ряды.
; Snake_Rows  — сколько рядов пройти перед возвратом в начало.
;
; Пример для площадки 20x20 единиц:
;   Snake_Row  = 3000  (3 сек вперёд/назад)
;   Snake_Step = 800   (0.8 сек вправо между рядами)
;   Snake_Rows = 5     (5 рядов = покрытие ~4 сек вправо)
Snake_Row   := 3000   ; длина ряда вперёд/назад (мс)
Snake_Step  := 800    ; смещение между рядами вправо (мс)
Snake_Rows  := 5      ; количество рядов до возврата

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
SnakeMode  := false
SquareStep := 1
SnakeRow   := 1      ; текущий ряд змейки
SnakeDir   := 1      ; 1 = вперёд (W), -1 = назад (S)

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
;  F5 — Маршрут змейка вкл/выкл
; ============================================================
F5::
    SquareMode := false
    CloverMode := false
    SetTimer, DoSquareRoute,  Off
    SetTimer, DoCloverSearch, Off
    SnakeMode := !SnakeMode
    if (SnakeMode) {
        SnakeRow := 1
        SnakeDir := 1
        ToolTip, [BOT] Змейка ЗАПУЩЕНА  F3=стоп
        SetTimer, DoSnakeRoute, -50
    } else {
        Gosub, StopAll
    }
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
    SnakeMode  := false
    SetTimer, DoSquareRoute,  Off
    SetTimer, DoCloverSearch, Off
    SetTimer, DoSnakeRoute,   Off
    ; Активируем Roblox и отпускаем клавиши — на случай если зажата
    if WinExist(RobloxTitle) {
        WinActivate, %RobloxTitle%
        WinWaitActive, %RobloxTitle%,, 1
        Send {w up}{a up}{s up}{d up}
    }
    ToolTip
return

; ============================================================
;  Маршрут змейка — покрывает всю площадь рядами
;
;  Схема (Snake_Rows = 4):
;
;  Старт
;  │ ряд 1: W (вперёд Snake_Row мс)
;  │ шаг:   D (вправо Snake_Step мс)
;  │ ряд 2: S (назад  Snake_Row мс)
;  │ шаг:   D (вправо Snake_Step мс)
;  │ ряд 3: W (вперёд Snake_Row мс)
;  │ шаг:   D (вправо Snake_Step мс)
;  │ ряд 4: S (назад  Snake_Row мс)
;  └→ возврат влево (A, Snake_Rows * Snake_Step мс) → повтор
;
; ============================================================
DoSnakeRoute:
    if (!SnakeMode) {
        SetTimer, DoSnakeRoute, Off
        return
    }

    WinActivate, %RobloxTitle%
    WinWaitActive, %RobloxTitle%,, 2

    ; Идём вперёд или назад в зависимости от текущего направления
    if (SnakeDir = 1) {
        rowKey := "w"
        dirLabel := "вперёд W"
    } else {
        rowKey := "s"
        dirLabel := "назад S"
    }

    ToolTip, [Змейка] Ряд %SnakeRow%/%Snake_Rows% (%dirLabel%)`nF3=стоп

    Send {%rowKey% down}
    Sleep %Snake_Row%
    Send {%rowKey% up}

    if (!SnakeMode)
        return

    ; Если это не последний ряд — шаг вправо на следующий ряд
    if (SnakeRow < Snake_Rows) {
        ToolTip, [Змейка] Шаг вправо D...`nF3=стоп
        Send {d down}
        Sleep %Snake_Step%
        Send {d up}
        SnakeDir := SnakeDir * -1
        SnakeRow := SnakeRow + 1
    } else {
        ; Все ряды пройдены — возвращаемся влево на старт
        returnTime := Snake_Step * (Snake_Rows - 1)
        ToolTip, [Змейка] Возврат влево A (%returnTime% мс)`nF3=стоп
        Send {a down}
        Sleep %returnTime%
        Send {a up}
        SnakeRow := 1
        SnakeDir := 1
    }

    if (SnakeMode)
        SetTimer, DoSnakeRoute, -10
return

; ============================================================
;  Квадратный маршрут
; ============================================================
DoSquareRoute:
    if (!SquareMode) {
        SetTimer, DoSquareRoute, Off
        return
    }

    if (SquareStep = 1) {
        key := "w"
        dur := RunTime_Forward
        label := "Вперёд W"
    } else if (SquareStep = 2) {
        key := "d"
        dur := RunTime_Right
        label := "Вправо D"
    } else if (SquareStep = 3) {
        key := "s"
        dur := RunTime_Back
        label := "Назад S"
    } else {
        key := "a"
        dur := RunTime_Left
        label := "Влево A"
    }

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

    ImageSearch, FoundX, FoundY, %SearchX1%, %SearchY1%, %SearchX2%, %SearchY2%, *%ImageVariance% %TemplatePath%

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
    x := parts[1]
    y := parts[2]
    w := parts[3]
    h := parts[4]
    hDC  := DllCall("GetDC",                  "UPtr", 0,   "UPtr")
    hMDC := DllCall("CreateCompatibleDC",     "UPtr", hDC, "UPtr")
    hBM  := DllCall("CreateCompatibleBitmap", "UPtr", hDC, "Int", w, "Int", h, "UPtr")
    DllCall("SelectObject", "UPtr", hMDC, "UPtr", hBM)
    DllCall("BitBlt", "UPtr", hMDC, "Int", 0, "Int", 0, "Int", w, "Int", h, "UPtr", hDC, "Int", x, "Int", y, "UInt", 0x00CC0020)
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "UPtr", hBM, "UPtr", 0, "UPtr*", pBitmap)
    DllCall("DeleteObject", "UPtr", hBM)
    DllCall("DeleteDC",     "UPtr", hMDC)
    DllCall("ReleaseDC",    "UPtr", 0, "UPtr", hDC)
    return pBitmap
}

Gdip_SaveBitmapToFile(pBitmap, sFile) {
    VarSetCapacity(pCodec, 16, 0)
    DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "UPtr", &pCodec)
    DllCall("gdiplus\GdipSaveImageToFile", "UPtr", pBitmap, "WStr", sFile, "UPtr", &pCodec, "UPtr", 0)
}

Gdip_DisposeImage(pBitmap) {
    DllCall("gdiplus\GdipDisposeImage", "UPtr", pBitmap)
}
