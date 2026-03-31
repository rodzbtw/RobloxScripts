; ============================================================
;  Roblox Bot - Квадратный маршрут + Детект зелёного клевера
;  AutoHotkey v1.x
; ============================================================
;
;  F1  - Запустить режим КВАДРАТНОГО МАРШРУТА
;  F2  - Запустить режим ПОИСКА КЛЕВЕРА (детект по цвету)
;  F3  - Остановить всё
;
; ============================================================

#NoEnv
#SingleInstance Force
SetWorkingDir %A_ScriptDir%
SetBatchLines -1

; --- Настройки квадратного маршрута ---
RunTime := 2000          ; мс бега в каждую сторону (2 секунды)

; --- Настройки детектора клевера ---
; Цвет зелёного клевера (подберите под вашу игру с помощью Window Spy)
CloverColor := 0x3CB371  ; Medium Sea Green - измените при необходимости
ColorVariance := 30       ; Допустимое отклонение цвета (0-255)
; Область поиска клевера на экране (измените под ваш монитор)
SearchX1 := 0
SearchY1 := 0
SearchX2 := A_ScreenWidth
SearchY2 := A_ScreenHeight

; Переключатели режимов
SquareMode := false
CloverMode := false

; ============================================================
;  F1 - Квадратный маршрут
; ============================================================
F1::
    CloverMode := false
    SquareMode := !SquareMode
    if (SquareMode) {
        ToolTip, Квадратный маршрут ЗАПУЩЕН (F3 - стоп)
        SetTimer, DoSquareRoute, 10
    } else {
        Gosub, StopAll
    }
return

; ============================================================
;  F2 - Детектор клевера
; ============================================================
F2::
    SquareMode := false
    CloverMode := !CloverMode
    if (CloverMode) {
        ToolTip, Поиск клевера ЗАПУЩЕН (F3 - стоп)
        SetTimer, DoCloverSearch, 100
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

StopAll:
    SquareMode := false
    CloverMode := false
    SetTimer, DoSquareRoute, Off
    SetTimer, DoCloverSearch, Off
    ; Отпустить все клавиши движения
    Send {w up}{a up}{s up}{d up}
    ToolTip
return

; ============================================================
;  Квадратный маршрут (W -> D -> S -> A -> повтор)
; ============================================================
DoSquareRoute:
    if (!SquareMode) {
        SetTimer, DoSquareRoute, Off
        return
    }

    ; Вперёд (W)
    Send {w down}
    Sleep %RunTime%
    Send {w up}

    if (!SquareMode)
        return

    ; Вправо (D)
    Send {d down}
    Sleep %RunTime%
    Send {d up}

    if (!SquareMode)
        return

    ; Назад (S)
    Send {s down}
    Sleep %RunTime%
    Send {s up}

    if (!SquareMode)
        return

    ; Влево (A)
    Send {a down}
    Sleep %RunTime%
    Send {a up}

    ; Таймер сам вызовет снова через 10 мс — но мы используем цикл через SetTimer
    ; Поэтому выключаем таймер и сразу перезапускаем
    SetTimer, DoSquareRoute, -10
return

; ============================================================
;  Детектор зелёного клевера
; ============================================================
DoCloverSearch:
    if (!CloverMode) {
        SetTimer, DoCloverSearch, Off
        return
    }

    ; Ищем пиксель нужного цвета на экране
    PixelSearch, FoundX, FoundY, %SearchX1%, %SearchY1%, %SearchX2%, %SearchY2%, %CloverColor%, %ColorVariance%, Fast RGB

    if (ErrorLevel = 0) {
        ; Клевер найден! Двигаемся к нему
        ToolTip, Клевер найден: %FoundX%`,%FoundY% — двигаюсь...
        Gosub, MoveToClover
    } else {
        ToolTip, Ищу клевер...
    }
return

; ============================================================
;  Движение к клеверу
;  Логика: сравниваем позицию клевера с центром экрана
;  и нажимаем нужные клавиши
; ============================================================
MoveToClover:
    CenterX := A_ScreenWidth  / 2
    CenterY := A_ScreenHeight / 2

    DeadZone := 80   ; пикселей — зона "уже рядом"
    MoveTime := 150  ; мс одного шага движения

    DX := FoundX - CenterX
    DY := FoundY - CenterY

    ; Если клевер далеко по X или Y — делаем шаг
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

        ; Вертикаль (в Roblox верх экрана = вперёд)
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
        ; Клевер в центре — подбираем (нажимаем E или F, зависит от игры)
        Send {e}
        Sleep 200
        ToolTip, Клевер подобран!
        Sleep 500
    }
return
