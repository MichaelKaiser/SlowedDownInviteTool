# Converts the source PNGs in assets/ into game-ready TGA textures (WoW only loads BLP/TGA) and
# draws the symbols of the alert popup.
# Usage: pwsh tools/convert-assets.ps1

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;

public static class AssetTools
{
    // Makes every pixel connected to the image border transparent when it is close to the border colour.
    public static void FloodBackground(byte[] bgra, int w, int h, int tolerance, int erode)
    {
        byte br = bgra[2], bg = bgra[1], bb = bgra[0];
        bool[] bgMask = new bool[w * h];
        var queue = new Queue<int>();

        Action<int, int> seed = (x, y) =>
        {
            int idx = y * w + x;
            if (!bgMask[idx] && Close(bgra, idx * 4, br, bg, bb, tolerance)) { bgMask[idx] = true; queue.Enqueue(idx); }
        };
        for (int x = 0; x < w; x++) { seed(x, 0); seed(x, h - 1); }
        for (int y = 0; y < h; y++) { seed(0, y); seed(w - 1, y); }

        while (queue.Count > 0)
        {
            int idx = queue.Dequeue();
            int x = idx % w, y = idx / w;
            if (x > 0) seed(x - 1, y);
            if (x < w - 1) seed(x + 1, y);
            if (y > 0) seed(x, y - 1);
            if (y < h - 1) seed(x, y + 1);
        }

        for (int pass = 0; pass < erode; pass++)
        {
            bool[] next = (bool[])bgMask.Clone();
            for (int y = 1; y < h - 1; y++)
                for (int x = 1; x < w - 1; x++)
                {
                    int i = y * w + x;
                    if (!bgMask[i] && (bgMask[i - 1] || bgMask[i + 1] || bgMask[i - w] || bgMask[i + w])) next[i] = true;
                }
            bgMask = next;
        }

        for (int i = 0; i < bgMask.Length; i++)
            if (bgMask[i]) { bgra[i * 4] = 0; bgra[i * 4 + 1] = 0; bgra[i * 4 + 2] = 0; bgra[i * 4 + 3] = 0; }
    }

    static bool Close(byte[] p, int o, byte r, byte g, byte b, int tol)
    {
        return Math.Abs(p[o + 2] - r) <= tol && Math.Abs(p[o + 1] - g) <= tol && Math.Abs(p[o] - b) <= tol;
    }

    // Converts premultiplied BGRA to straight alpha.
    public static void Unpremultiply(byte[] bgra)
    {
        for (int i = 0; i < bgra.Length; i += 4)
        {
            int a = bgra[i + 3];
            if (a == 0 || a == 255) continue;
            for (int c = 0; c < 3; c++) bgra[i + c] = (byte)Math.Min(255, bgra[i + c] * 255 / a);
        }
    }

    // Uncompressed 32-bit TGA, top-left origin, 8 alpha bits.
    public static void WriteTga(string path, byte[] bgra, int w, int h)
    {
        using (var fs = new FileStream(path, FileMode.Create))
        {
            byte[] header = new byte[18];
            header[2] = 2;
            header[12] = (byte)(w & 255); header[13] = (byte)(w >> 8);
            header[14] = (byte)(h & 255); header[15] = (byte)(h >> 8);
            header[16] = 32;
            header[17] = 0x28;
            fs.Write(header, 0, header.Length);
            fs.Write(bgra, 0, bgra.Length);
        }
    }
}
'@

function Get-Pixels($bitmap) {
    $rect = New-Object System.Drawing.Rectangle 0, 0, $bitmap.Width, $bitmap.Height
    $data = $bitmap.LockBits($rect, 'ReadOnly', $bitmap.PixelFormat)
    $bytes = New-Object byte[] ($data.Stride * $bitmap.Height)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $bytes, 0, $bytes.Length)
    $bitmap.UnlockBits($data)
    # The leading comma keeps the array as byte[] instead of unrolling it into Object[] (which would be copied on every call).
    return ,$bytes
}

function Set-Pixels($bitmap, [byte[]]$bytes) {
    $rect = New-Object System.Drawing.Rectangle 0, 0, $bitmap.Width, $bitmap.Height
    $data = $bitmap.LockBits($rect, 'WriteOnly', $bitmap.PixelFormat)
    [System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, $data.Scan0, $bytes.Length)
    $bitmap.UnlockBits($data)
}

function Convert-Icon($sourcePath, $cropX, $cropY, $cropSize, $outPath, $tolerance, $erode = 3, $size = 64) {
    $source = [System.Drawing.Bitmap]::FromFile($sourcePath)
    try {
        $crop = New-Object System.Drawing.Bitmap $cropSize, $cropSize, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($crop)
        $g.DrawImage($source, (New-Object System.Drawing.Rectangle 0, 0, $cropSize, $cropSize), $cropX, $cropY, $cropSize, $cropSize, 'Pixel')
        $g.Dispose()

        if ($tolerance -ge 0) {
            $pixels = Get-Pixels $crop
            [AssetTools]::FloodBackground($pixels, $cropSize, $cropSize, $tolerance, $erode)
            Set-Pixels $crop $pixels
        }

        # Premultiplied destination avoids a coloured halo around the transparent edge when scaling down.
        Save-Tga $crop $outPath $size
        $crop.Dispose()
    }
    finally {
        $source.Dispose()
    }
}

function Save-Tga($bitmap, $outPath, $size) {
    $small = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format32bppPArgb)
    $g = [System.Drawing.Graphics]::FromImage($small)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.CompositingMode = 'SourceCopy'
    $g.PixelOffsetMode = 'HighQuality'
    $g.DrawImage($bitmap, 0, 0, $size, $size)
    $g.Dispose()

    $out = Get-Pixels $small
    [AssetTools]::Unpremultiply($out)
    [AssetTools]::WriteTga($outPath, $out, $size, $size)
    $small.Dispose()
    Write-Host "Wrote $outPath"
}

$assets = (Resolve-Path (Join-Path $PSScriptRoot '..\assets')).Path

# Sources that already carry an alpha channel are only scaled (tolerance -1 = no background removal).
Convert-Icon "$assets\minimap_icon.png" 0 0 1024 "$assets\minimap_icon.tga" -1
Convert-Icon "$assets\addon_icon.png" 0 0 1024 "$assets\addon_icon.tga" -1

# role_icons.png is a 1024x1024 sheet without alpha and three round icons in one row (tank, heal, dps).
$roleSize = 310
$roleY = 332
Convert-Icon "$assets\role_icons.png" 31 $roleY $roleSize "$assets\role_tank.tga" 40
Convert-Icon "$assets\role_icons.png" 357 $roleY $roleSize "$assets\role_heal.tga" 40
Convert-Icon "$assets\role_icons.png" 681 $roleY $roleSize "$assets\role_dps.tga" 40

# The alert symbols have no source image: they are drawn on a 256x256 canvas and scaled down.
function Get-Color($hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }

function Get-Points($coordinates) {
    $points = for ($i = 0; $i -lt $coordinates.Count; $i += 2) {
        New-Object System.Drawing.PointF $coordinates[$i], $coordinates[$i + 1]
    }
    return ,[System.Drawing.PointF[]]$points
}

function Add-Polygon($g, $coordinates, $fill, $border, $borderWidth) {
    $points = Get-Points $coordinates
    $g.FillPolygon((New-Object System.Drawing.SolidBrush (Get-Color $fill)), $points)
    $pen = New-Object System.Drawing.Pen (Get-Color $border), $borderWidth
    $pen.LineJoin = 'Round'
    $g.DrawPolygon($pen, $points)
}

function Add-Circle($g, $x, $y, $radius, $fill) {
    $brush = New-Object System.Drawing.SolidBrush (Get-Color $fill)
    $g.FillEllipse($brush, $x - $radius, $y - $radius, 2 * $radius, 2 * $radius)
}

# Centred on the glyph outlines, not on the line box of the font
function Add-Text($g, $text, $emSize, $x, $y, $fill) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $family = New-Object System.Drawing.FontFamily 'Arial'
    $path.AddString($text, $family, [int][System.Drawing.FontStyle]::Bold, $emSize,
        (New-Object System.Drawing.PointF 0, 0), [System.Drawing.StringFormat]::GenericTypographic)
    $bounds = $path.GetBounds()
    $move = New-Object System.Drawing.Drawing2D.Matrix
    $move.Translate($x - $bounds.X - $bounds.Width / 2, $y - $bounds.Y - $bounds.Height / 2)
    $path.Transform($move)
    $g.FillPath((New-Object System.Drawing.SolidBrush (Get-Color $fill)), $path)
}

function New-Symbol($outPath, [scriptblock]$draw, $size = 64) {
    $canvas = New-Object System.Drawing.Bitmap 256, 256, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($canvas)
    $g.SmoothingMode = 'AntiAlias'
    & $draw $g
    $g.Dispose()
    Save-Tga $canvas $outPath $size
    $canvas.Dispose()
}

New-Symbol "$assets\alert_warning.tga" {
    param($g)
    Add-Polygon $g @(128, 20, 244, 224, 12, 224) '#FFCC00' '#3A2A00' 16
    Add-Polygon $g @(110, 84, 146, 84, 138, 162, 118, 162) '#1A1200' '#1A1200' 6
    Add-Circle $g 128 192 18 '#1A1200'
}

New-Symbol "$assets\alert_stop.tga" {
    param($g)
    Add-Polygon $g @(78, 6, 178, 6, 250, 78, 250, 178, 178, 250, 78, 250, 6, 178, 6, 78) '#C81414' '#7A0A0A' 4
    Add-Polygon $g @(84, 22, 172, 22, 234, 84, 234, 172, 172, 234, 84, 234, 22, 172, 22, 84) '#C81414' '#FFFFFF' 10
    Add-Text $g 'STOP' 80 128 128 '#FFFFFF'
}

New-Symbol "$assets\alert_question.tga" {
    param($g)
    Add-Circle $g 128 128 122 '#FFFFFF'
    Add-Circle $g 128 128 110 '#2E6FD0'
    Add-Text $g '?' 196 128 128 '#FFFFFF'
}

# A banner with swallow-tailed ends
New-Symbol "$assets\alert_info.tga" {
    param($g)
    Add-Polygon $g @(5, 56, 251, 56, 232, 128, 251, 200, 5, 200, 24, 128) '#1F7A8C' '#FFFFFF' 10
    Add-Text $g 'Info' 86 128 128 '#FFFFFF'
}

# Circle behind the number of waiting alerts
New-Symbol "$assets\alert_badge.tga" {
    param($g)
    Add-Circle $g 128 128 124 '#FFFFFF'
    Add-Circle $g 128 128 104 '#D62828'
} 32
