; ============================================================
;  Roblox Bot - Квадратный маршрут + Детект клевера по шаблону
;  AutoHotkey v1.x
; ============================================================
;
;  КЛАВИШИ:
;    F1  - Квадратный маршрут (вкл/выкл)
;    F2  - Режим поиска клевера (вкл/выкл)
;    F3  - Остановить всё
;    F4  - Сделать скриншот шаблона клевера (навести курсор на клевер!)
;
;  ПЕРЕД ПЕРВЫМ ЗАПУСКОМ F2:
;    1. Подойдите к клеверу в игре
;    2. Наведите курсор ТОЧНО на центр клевера
;    3. Нажмите F4 — будет сохранён шаблон clover_template.png
;    4. Теперь нажимайте F2 для поиска
;
; ============================================================

#NoEnv
#SingleInstance Force
SetWorkingDir %A_ScriptDir%
SetBatchLines -1

; ============================================================
;  НАСТРОЙКИ — ИЗМЕНЯЙТЕ ПОД СЕБЯ
; ============================================================

; --- Название окна Roblox (часть названия достаточно) ---
RobloxTitle := "Roblox"

; --- Квадратный маршрут ---
; Время движения в каждую сторону в миллисекундах
; 1000 мс = 1 секунда
; Чтобы сузить квадрат — уменьшите значение, расширить — увеличьте
RunTime_Forward  := 2000   ; вперёд  (W)
RunTime_Right    := 2000   ; вправо  (D)
RunTime_Back     := 2000   ; назад   (S)
RunTime_Left     := 2000   ; влево   (A)

; --- Детектор клевера ---
TemplatePath     := A_ScriptDir "\clover_template.png"
TemplateHalfSize := 20     ; половина размера вырезаемого шаблона (пикселей)

; Область поиска клевера — сужаем до нижней половины экрана
; (клевер на земле, небо и деревья вверху нас не интересуют)
SearchX1 := Round(A_ScreenWidth  * 0.1)   ; 10% от левого края
SearchY1 := Round(A_ScreenHeight * 0.4)   ; 40% от верхнего края (ниже горизонта)
SearchX2 := Round(A_ScreenWidth  * 0.9)   ; 90% от левого края
SearchY2 := Round(A_ScreenHeight * 0.95)  ; 95% от верхнего края

; Допуск при ImageSearch (0 = точное совпадение, 50 = нечёткий поиск)
ImageVariance    := 40

; Зона "уже рядом" в пикселях — не двигаться если клевер почти в центре
DeadZone         := 90

; Время одного шага движения к клеверу (мс)
MoveTime         := 180

; Кнопка подбора предмета в игре
PickupKey        := "e"

; ============================================================
;  ИНИЦИАЛИЗАЦИЯ
; ============================================================

SquareMode := false
CloverMode := false
global SquareStep := 1   ; текущий шаг квадрата

; ============================================================
;  F1 - Квадратный маршрут (вкл/выкл)
; ============================================================
F1::
    CloverMode := false
    SetTimer, DoCloverSearch, Off
    SquareMode := !SquareMode
    if (SquareMode) {
        SquareStep := 1
        ToolTip, [F1] Квадратный маршрут ЗАПУЩЕН`n[F3] Стоп
        SetTimer, DoSquareRoute, -10
    } else {
        Gosub, StopAll
    }
return

; ============================================================
;  F2 - Детектор клевера (вкл/выкл)
; ============================================================
F2::
    if (!FileExist(TemplatePath)) {
        MsgBox, 48, Шаблон не найден, Сначала нажмите F4 наведя курсор на клевер!`n`nФайл не найден: %TemplatePath%
        return
    }
    SquareMode := false
    SetTimer, DoSquareRoute, Off
    Send {w up}{a up}{s up}{d up}
    CloverMode := !CloverMode
    if (CloverMode) {
        ToolTip, [F2] Поиск клевера ЗАПУЩЕН`n[F3] Стоп
        SetTimer, DoCloverSearch, 200
    } else {
        Gosub, StopAll
    }
return

; ============================================================
;  F3 - Стоп
; ============================================================
F3::
    Gosub, StopAll
return

; ============================================================
;  F4 - Сохранить шаблон клевера (навести курсор на клевер)
; ============================================================
F4::
    MouseGetPos, mx, my
    x1 := mx - TemplateHalfSize
    y1 := my - TemplateHalfSize
    x2 := mx + TemplateHalfSize
    y2 := my + TemplateHalfSize

    ; Делаем скриншот области вокруг курсора
    pToken := Gdip_Startup()
    pBitmap := Gdip_BitmapFromScreen(x1 "|" y1 "|" (TemplateHalfSize*2) "|" (TemplateHalfSize*2))
    Gdip_SaveBitmapToFile(pBitmap, TemplatePath)
    Gdip_DisposeImage(pBitmap)
    Gdip_Shutdown(pToken)

    ToolTip, Шаблон сохранён:`n%TemplatePath%`nРазмер: %TemplateHalfSize%x%TemplateHalfSize% px
    Sleep, 2000
    ToolTip
return

; ============================================================
;  Стоп — отпустить все клавиши
; ============================================================
StopAll:
    SquareMode := false
    CloverMode := false
    SetTimer, DoSquareRoute, Off
    SetTimer, DoCloverSearch, Off
    ; Отправляем в окно Roblox напрямую
    ControlSend,, {w up}{a up}{s up}{d up}, %RobloxTitle%
    ToolTip
return

; ============================================================
;  Квадратный маршрут — отправка клавиш в окно Roblox
;  Работает даже когда Roblox свёрнут
; ============================================================
DoSquareRoute:
    if (!SquareMode) {
        SetTimer, DoSquareRoute, Off
        return
    }

    if (SquareStep = 1) {
        key := "w"
        dur := RunTime_Forward
        label := "Вперёд (W)"
    } else if (SquareStep = 2) {
        key := "d"
        dur := RunTime_Right
        label := "Вправо (D)"
    } else if (SquareStep = 3) {
        key := "s"
        dur := RunTime_Back
        label := "Назад (S)"
    } else {
        key := "a"
        dur := RunTime_Left
        label := "Влево (A)"
    }

    ToolTip, [Квадрат] Шаг %SquareStep%/4: %label%`n[F3] Стоп

    ; Отправляем в окно Roblox даже если оно свёрнуто
    ControlSend,, {%key% down}, %RobloxTitle%
    Sleep %dur%
    ControlSend,, {%key% up}, %RobloxTitle%

    ; Переход к следующему шагу
    SquareStep := (SquareStep >= 4) ? 1 : SquareStep + 1

    if (SquareMode)
        SetTimer, DoSquareRoute, -10
return

; ============================================================
;  Детектор клевера через ImageSearch (по шаблону PNG)
;  Работает даже когда Roblox свёрнут
; ============================================================
DoCloverSearch:
    if (!CloverMode) {
        SetTimer, DoCloverSearch, Off
        return
    }

    ; ImageSearch с допуском по цвету
    ImageSearch, FoundX, FoundY, %SearchX1%, %SearchY1%, %SearchX2%, %SearchY2%, *%ImageVariance% %TemplatePath%

    if (ErrorLevel = 0) {
        ToolTip, [Клевер] Найден: %FoundX%`,%FoundY% — иду...
        Gosub, MoveToClover
    } else {
        ToolTip, [Клевер] Ищу...`nОбласть: (%SearchX1%`,%SearchY1%) → (%SearchX2%`,%SearchY2%)
    }
return

; ============================================================
;  Движение к клеверу через ControlSend (работает в фоне)
; ============================================================
MoveToClover:
    ; Центр игрового экрана
    CenterX := A_ScreenWidth  / 2
    CenterY := A_ScreenHeight / 2

    DX := FoundX - CenterX
    DY := FoundY - CenterY

    if (Abs(DX) > DeadZone or Abs(DY) > DeadZone) {

        ; Горизонталь
        if (DX > DeadZone) {
            ControlSend,, {d down}, %RobloxTitle%
            Sleep %MoveTime%
            ControlSend,, {d up}, %RobloxTitle%
        } else if (DX < -DeadZone) {
            ControlSend,, {a down}, %RobloxTitle%
            Sleep %MoveTime%
            ControlSend,, {a up}, %RobloxTitle%
        }

        ; Вертикаль
        if (DY < -DeadZone) {
            ControlSend,, {w down}, %RobloxTitle%
            Sleep %MoveTime%
            ControlSend,, {w up}, %RobloxTitle%
        } else if (DY > DeadZone) {
            ControlSend,, {s down}, %RobloxTitle%
            Sleep %MoveTime%
            ControlSend,, {s up}, %RobloxTitle%
        }

    } else {
        ; Клевер в центре — подбираем
        ControlSend,, {%PickupKey%}, %RobloxTitle%
        ToolTip, [Клевер] Подобран!
        Sleep 800
    }
return

; ============================================================
;  Gdip — встроенная мини-библиотека для скриншота шаблона
;  AHK v1 совместимая версия (VarSetCapacity вместо Buffer)
;  (нужна только для F4, ImageSearch работает без неё)
; ============================================================
Gdip_Startup() {
    if !DllCall("GetModuleHandle", "str", "gdiplus", "Ptr")
        DllCall("LoadLibrary", "str", "gdiplus")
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
    hDC  := DllCall("GetDC",               "UPtr", 0,    "UPtr")
    hMDC := DllCall("CreateCompatibleDC",  "UPtr", hDC,  "UPtr")
    hBM  := DllCall("CreateCompatibleBitmap", "UPtr", hDC, "Int", w, "Int", h, "UPtr")
    DllCall("SelectObject", "UPtr", hMDC, "UPtr", hBM)
    DllCall("BitBlt", "UPtr", hMDC, "Int", 0, "Int", 0, "Int", w, "Int", h
                    , "UPtr", hDC,  "Int", x, "Int", y, "UInt", 0x00CC0020)
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "UPtr", hBM, "UPtr", 0, "UPtr*", pBitmap)
    DllCall("DeleteObject",  "UPtr", hBM)
    DllCall("DeleteDC",      "UPtr", hMDC)
    DllCall("ReleaseDC",     "UPtr", 0, "UPtr", hDC)
    return pBitmap
}

Gdip_SaveBitmapToFile(pBitmap, sFile) {
    ; CLSID для PNG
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
