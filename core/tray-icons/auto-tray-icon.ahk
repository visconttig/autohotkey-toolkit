; auto-tray-icon.ahk - AutoHotkey v1.1.34+ (32-bit and 64-bit)
; Install under autohotkey-toolkit\core\tray-icons\.
; Inject with /include, or #Include this file at the start of a script.
; No external libraries, images, persistent timers or registry writes.
; Identity is the case-insensitive script basename, never a path.

AutoTrayIcon()

AutoTrayIcon(Label := "", RGB := "") {
    local
    ; A script deliberately using #NoTrayIcon should remain hidden.
    if (A_IconHidden)
        return false

    try {
        SplitPath, A_LineFile,, moduleDir
        SplitPath, moduleDir,, coreDir
        SplitPath, coreDir,, root
        key := ATI_Key(A_ScriptName)
        identity := ATI_Assign(root, key)

        if (Label = "")
            Label := identity.label
        StringUpper, Label, Label
        if !RegExMatch(Label, "^[A-Z0-9]{1,2}$")
            throw Exception("Badge must contain 1 or 2 letters or digits.")
        if (RGB = "")
            RGB := identity.color
        RGB := RegExReplace(RGB, "^#")
        if !RegExMatch(RGB, "i)^[0-9a-f]{6}$")
            throw Exception("Color must contain six hexadecimal digits.")

        ; AHK v1 treats direct quoted-string concatenation as non-numeric.
        ; Store the hex string first, then convert it in a separate expression.
        hexColor := "0x" . RGB
        numericColor := hexColor + 0
        if (Format("{:06X}", numericColor) != RGB)
            throw Exception("Could not convert badge color: " . RGB)
        hIcon := ATI_CreateIcon(Label, numericColor)
        if (!hIcon)
            throw Exception("Could not create the tray icon.")
        try {
            ; The asterisk makes AHK copy the handle; we own the original.
            Menu, Tray, Icon, % "HICON:*" . hIcon, 1, 1
            Menu, Tray, Tip, % SubStr(A_ScriptName . " [" . Label . "]", 1, 127)
            OutputDebug, % "AutoTrayIcon: " . A_ScriptName . " [" . Label . "] #" . RGB
        } finally {
            DllCall("user32\DestroyIcon", "Ptr", hIcon)
        }
        return true
    } catch e {
        ; The main script should still start even if icon creation fails.
        OutputDebug, % "AutoTrayIcon: " . e.Message
        return false
    }
}

ATI_Key(filename) {
    local
    SplitPath, filename,,,, stem
    StringLower, stem, stem
    return stem
}

ATI_Assign(root, target) {
    local
    ; Paths are only used for discovery. Each distinct filename owns one badge.
    files := {}, catalog := ""
    pattern := root . "\*.ahk"
    Loop, Files, %pattern%, FR
    {
        key := ATI_Key(A_LoopFileName)
        ; Known support files, not standalone entry points.
        if (key = "va" || key = "autotrayicon" || key = "auto-tray-icon")
            continue
        if files.HasKey(key) {
            files[key] += 1
            continue
        }
        files[key] := 1
        catalog .= key . "`n"
    }
    ; Duplicate names intentionally share one identity; flag the naming issue.
    if (files.HasKey(target) && files[target] > 1)
        OutputDebug, % "AutoTrayIcon: duplicate script name: " . target . ".ahk (" . files[target] . " files). Rename duplicates."
    ; Also support an explicitly launched script outside the scanned catalog.
    if !files.HasKey(target)
        catalog .= target . "`n"
    Sort, catalog

    palette := ["2563EB", "DC2626", "16A34A", "9333EA", "F59E0B"
              , "06B6D4", "DB2777", "4F46E5", "A3E635", "EA580C"
              , "7DD3FC", "C026D3", "0D9488", "92400E", "65A30D"
              , "F43F5E"]
    usedLabels := {}, usedColors := {}
    Loop, Parse, catalog, `n, `r
    {
        key := A_LoopField
        if (key = "")
            continue
        label := ATI_Label(key, usedLabels)
        usedLabels[label] := true
        start := Mod(ATI_Hash(key), palette.Length()) + 1
        color := palette[start]
        Loop, % palette.Length()
        {
            candidate := palette[Mod(start + A_Index - 2, palette.Length()) + 1]
            if !usedColors.HasKey(candidate) {
                color := candidate
                break
            }
        }
        usedColors[color] := true
        if (key = target)
            return {label: label, color: color}
    }
    throw Exception("Could not assign an identity to " . target)
}

ATI_Hash(value) {
    local
    h := 0
    Loop, Parse, value
        h := Mod(h * 131 + Asc(A_LoopField), 2147483647)
    return h
}

ATI_Label(key, used) {
    local
    words := StrSplit(RegExReplace(key, "[^a-z0-9]+", " "), " ")
    initials := "", flat := ""
    for wordIndex, word in words {
        if (word = "")
            continue
        initials .= SubStr(word, 1, 1)
        flat .= word
    }
    StringUpper, initials, initials
    StringUpper, flat, flat
    first := SubStr(flat, 1, 1)
    if (first = "")
        first := "X"
    preferred := StrLen(initials) >= 2 ? SubStr(initials, 1, 2) : SubStr(flat, 1, 2)
    if (preferred = "")
        preferred := "X"
    if !used.HasKey(preferred)
        return preferred

    ; Resolve collisions: first/last initials, then the remaining letters.
    candidate := first . SubStr(initials, 0)
    if (StrLen(candidate) = 2 && !used.HasKey(candidate))
        return candidate
    Loop, Parse, flat
    {
        candidate := first . A_LoopField
        if !used.HasKey(candidate)
            return candidate
    }
    alphabet := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    Loop, Parse, alphabet
    {
        candidate := first . A_LoopField
        if !used.HasKey(candidate)
            return candidate
    }
    Loop, Parse, alphabet
    {
        a := A_LoopField
        Loop, Parse, alphabet
        {
            candidate := a . A_LoopField
            if !used.HasKey(candidate)
                return candidate
        }
    }
    throw Exception("All two-character labels are already assigned.")
}

ATI_Luminance(rgb) {
    local
    ; Choose black or white lettering for maximum WCAG contrast.
    channels := [(rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255]
    weights := [0.2126, 0.7152, 0.0722], result := 0.0
    for i, channel in channels {
        v := channel / 255.0
        result += weights[i] * (v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4)
    }
    return result
}

ATI_WhiteBackground(rgb) {
    local
    ; Keep white text readable: target at least 5:1 nominal contrast.
    ; Only darken colors that need it, preserving the original hue.
    while (ATI_Luminance(rgb) > 0.16) {
        r := Floor(((rgb >> 16) & 255) * 0.96)
        g := Floor(((rgb >> 8) & 255) * 0.96)
        b := Floor((rgb & 255) * 0.96)
        rgb := (r << 16) | (g << 8) | b
    }
    return rgb
}

ATI_CreateIcon(label, rgb) {
    local
    rgb := ATI_WhiteBackground(rgb)
    ; Render at Windows' small-icon size, in a top-down 32-bit DIB.
    size := DllCall("user32\GetSystemMetrics", "Int", 49, "Int")
    size := Max(16, Min(64, size))
    dc := 0, dib := 0, mask := 0, font := 0, oldBmp := 0, oldFont := 0
    try {
        dc := DllCall("gdi32\CreateCompatibleDC", "Ptr", 0, "Ptr")
        if (!dc)
            throw Exception("CreateCompatibleDC failed.")
        VarSetCapacity(bi, 40, 0)
        NumPut(40, bi, 0, "UInt")
        NumPut(size, bi, 4, "Int")
        NumPut(-size, bi, 8, "Int")
        NumPut(1, bi, 12, "UShort")
        NumPut(32, bi, 14, "UShort")
        bits := 0
        dib := DllCall("gdi32\CreateDIBSection", "Ptr", dc, "Ptr", &bi
                     , "UInt", 0, "PtrP", bits, "Ptr", 0, "UInt", 0, "Ptr")
        if (!dib || !bits)
            throw Exception("CreateDIBSection failed.")
        oldBmp := DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", dib, "Ptr")
        if (!oldBmp || oldBmp = -1)
            throw Exception("Could not select bitmap.")
        ; Use every pixel of the native tray-icon canvas; no transparent inset.
        DllCall("gdi32\GdiFlush")
        pixel := 4278190080 + rgb ; 0xFF000000 + RGB, unsigned ARGB
        Loop, % size * size
            NumPut(pixel, bits + 0, (A_Index - 1) * 4, "UInt")
        if (NumGet(bits + 0, 0, "UInt") != pixel)
            throw Exception("Badge background pixel verification failed.")

        ; Keep the letters tall. Condense wide labels before reducing height.
        ; Reserve only one device pixel per side at 16px (scale for high DPI).
        margin := Max(1, Round(size / 16))
        fitWidth := size - 2 * margin
        height := Floor(size * 0.94)
        fontWidth := 0
        Loop
        {
            font := DllCall("gdi32\CreateFontW", "Int", -height, "Int", fontWidth
                         , "Int", 0, "Int", 0, "Int", 700, "UInt", 0
                         , "UInt", 0, "UInt", 0, "UInt", 1, "UInt", 0
                         , "UInt", 0, "UInt", 4, "UInt", 0, "WStr", "Segoe UI", "Ptr")
            if (!font)
                throw Exception("CreateFont failed.")
            oldFont := DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font, "Ptr")
            if (!oldFont || oldFont = -1)
                throw Exception("Could not select font.")
            VarSetCapacity(extent, 8, 0)
            if !DllCall("gdi32\GetTextExtentPoint32W", "Ptr", dc, "WStr", label
                      , "Int", StrLen(label), "Ptr", &extent)
                throw Exception("Could not measure badge text.")
            textWidth := NumGet(extent, 0, "Int")
            if (textWidth <= fitWidth)
                break
            ; TEXTMETRICW.tmAveCharWidth is the sixth LONG (offset 20).
            if (fontWidth = 0) {
                VarSetCapacity(tm, 60, 0)
                if !DllCall("gdi32\GetTextMetricsW", "Ptr", dc, "Ptr", &tm)
                    throw Exception("Could not measure font width.")
                averageWidth := NumGet(tm, 20, "Int")
                fontWidth := Max(2, Min(averageWidth - 1, Floor(averageWidth * fitWidth / textWidth)))
            } else if (fontWidth > 2) {
                fontWidth--
            } else {
                ; Fallback only if the font mapper cannot fit even a narrow font.
                if (height <= 6)
                    throw Exception("Could not fit badge text.")
                height--
                fontWidth := 0
            }
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", oldFont)
            oldFont := 0
            DllCall("gdi32\DeleteObject", "Ptr", font)
            font := 0
        }
        DllCall("gdi32\SetBkMode", "Ptr", dc, "Int", 1)
        ink := 0xFFFFFF ; Consistent high-contrast white lettering.
        DllCall("gdi32\SetTextColor", "Ptr", dc, "UInt", ink)
        VarSetCapacity(rect, 16, 0)
        NumPut(margin, rect, 0, "Int")
        NumPut(size - margin, rect, 8, "Int"), NumPut(size, rect, 12, "Int")
        if !DllCall("user32\DrawTextW", "Ptr", dc, "WStr", label, "Int", -1
                  , "Ptr", &rect, "UInt", 0x825, "Int")
            throw Exception("DrawText failed.")
        DllCall("gdi32\GdiFlush")
        ; Verify that the background survived text drawing before creating HICON.
        if ((NumGet(bits + 0, 0, "UInt") & 0xFFFFFF) != rgb)
            throw Exception("Badge background changed during text rendering.")
        ; Restore opacity after GDI drawing, rounding only the corners.
        ; No inset, scaling, extra padding, or change to the text geometry.
        ; Four-by-four subpixel sampling yields smooth, subtle corner edges.
        radius := Max(2.0, size * 0.16)
        radiusSq := radius * radius
        maskStride := ((size + 15) // 16) * 2
        VarSetCapacity(maskBits, maskStride * size, 0)
        Loop, % size * size
        {
            idx := A_Index - 1
            x := Mod(idx, size), y := idx // size
            cx := Min(x, size - 1 - x), cy := Min(y, size - 1 - y)
            alpha := 255
            if (cx < radius && cy < radius) {
                covered := 0
                Loop, 4
                {
                    sx := cx + (A_Index - 0.5) / 4
                    dx := Max(0, radius - sx)
                    Loop, 4
                    {
                        sy := cy + (A_Index - 0.5) / 4
                        dy := Max(0, radius - sy)
                        if (dx * dx + dy * dy <= radiusSq)
                            covered++
                    }
                }
                alpha := Round(255 * covered / 16)
            }
            p := idx * 4
            ; Win32 alpha blending expects premultiplied BGRA channels.
            if (alpha < 255) {
                Loop, 3
                {
                    channelOffset := p + A_Index - 1
                    channel := NumGet(bits + 0, channelOffset, "UChar")
                    NumPut(Round(channel * alpha / 255), bits + 0, channelOffset, "UChar")
                }
            }
            NumPut(alpha, bits + 0, p + 3, "UChar")
            ; AND mask: 1 only for fully transparent pixels (MSB first).
            if (alpha = 0) {
                maskOffset := y * maskStride + (x // 8)
                maskByte := NumGet(maskBits, maskOffset, "UChar")
                NumPut(maskByte | (0x80 >> Mod(x, 8)), maskBits, maskOffset, "UChar")
            }
        }
        DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", oldBmp)
        oldBmp := 0

        ; Monochrome AND mask matches the fully transparent corner pixels.
        mask := DllCall("gdi32\CreateBitmap", "Int", size, "Int", size
                     , "UInt", 1, "UInt", 1, "Ptr", &maskBits, "Ptr")
        if (!mask)
            throw Exception("CreateBitmap failed.")
        offset := A_PtrSize = 8 ? 16 : 12
        VarSetCapacity(ii, offset + 2 * A_PtrSize, 0)
        NumPut(1, ii, 0, "Int")
        NumPut(mask, ii, offset, "Ptr")
        NumPut(dib, ii, offset + A_PtrSize, "Ptr")
        return DllCall("user32\CreateIconIndirect", "Ptr", &ii, "Ptr")
    } finally {
        if (oldFont && oldFont != -1)
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", oldFont)
        if (oldBmp && oldBmp != -1)
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", oldBmp)
        if (font)
            DllCall("gdi32\DeleteObject", "Ptr", font)
        if (mask)
            DllCall("gdi32\DeleteObject", "Ptr", mask)
        if (dib)
            DllCall("gdi32\DeleteObject", "Ptr", dib)
        if (dc)
            DllCall("gdi32\DeleteDC", "Ptr", dc)
    }
}
