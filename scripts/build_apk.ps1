param(
    [string]$FlutterBin = "C:\Users\yasin\Desktop\flutter\bin\flutter.bat",
    [string]$DriveLetter = "Z:",
    [switch]$EnableDemoMode
)

$ErrorActionPreference = "Stop"

$mobileDir = (Resolve-Path (Join-Path $PSScriptRoot "..\mobile")).Path
Write-Host "Mobile klasoru: $mobileDir"

if (Test-Path "$DriveLetter\") {
    subst $DriveLetter /D | Out-Null
}

subst $DriveLetter $mobileDir
try {
    Push-Location "$DriveLetter\"
    try {
        # Eski bozuk yol onbellegini temizle (PROJELERIM Turkce I kaynakli asset kaybini onler)
        $stalePaths = @(
            "$DriveLetter\build\app\intermediates\flutter",
            "$DriveLetter\build\app\intermediates\assets",
            "$DriveLetter\build\app\outputs\flutter-apk"
        )
        foreach ($p in $stalePaths) {
            if (Test-Path $p) {
                Remove-Item -Path $p -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        $buildArgs = @("build", "apk", "--release", "--no-tree-shake-icons")
        if ($EnableDemoMode) {
            $buildArgs += "--dart-define=ENABLE_DEMO_MODE=true"
            Write-Host "APK derleniyor (Demo Rol Secici AKTIF, --no-tree-shake-icons)..."
        } else {
            Write-Host "APK derleniyor (--no-tree-shake-icons ile tum Material ikonlar korunuyor)..."
        }
        & $FlutterBin @buildArgs
        if ($LASTEXITCODE -ne 0) {
            throw "Flutter APK derlemesi basarisiz oldu (exit code: $LASTEXITCODE)"
        }

        $apkPath = "$DriveLetter\build\app\outputs\flutter-apk\app-release.apk"
        if (-not (Test-Path $apkPath)) {
            throw "APK dosyasi bulunamadi: $apkPath"
        }

        # APK icinde MaterialIcons-Regular.otf ve FontManifest.json oldugunu dogrula
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($apkPath)
        try {
            $iconFont = $zip.Entries | Where-Object { $_.FullName -like "*MaterialIcons-Regular.otf" }
            $fontManifest = $zip.Entries | Where-Object { $_.FullName -like "*FontManifest.json" }
            if (-not $iconFont -or -not $fontManifest) {
                throw "HATA: APK icinde MaterialIcons-Regular.otf veya FontManifest.json eksik!"
            }
            Write-Host "DOGRULANDI: $($iconFont.FullName) ($($iconFont.Length) bayt)"
            Write-Host "DOGRULANDI: $($fontManifest.FullName) ($($fontManifest.Length) bayt)"
        } finally {
            $zip.Dispose()
        }

        Write-Host "BASARILI! Guncel APK hazir: $(Join-Path $mobileDir 'build\app\outputs\flutter-apk\app-release.apk')"
    } finally {
        Pop-Location
    }
} finally {
    if (Test-Path "$DriveLetter\") {
        subst $DriveLetter /D | Out-Null
    }
}
