# Хөгжүүлэлтийн орчныг бэлдэх скрипт (Windows / PowerShell)
#
#   .\scripts\setup.ps1
#
# Өгөгдлийн сангийн холболтыг backend\.env дотор тохируулсан байх шаардлагатай.

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

Write-Host "=== Yuhiihve орчин бэлдэж байна ===" -ForegroundColor Cyan

# ---------------------------------------------------------------- Backend
Set-Location (Join-Path $root "backend")

if (-not (Test-Path ".venv")) {
    Write-Host "`n[1/5] Виртуал орчин үүсгэж байна..." -ForegroundColor Yellow
    python -m venv .venv
} else {
    Write-Host "`n[1/5] Виртуал орчин аль хэдийн байна." -ForegroundColor DarkGray
}

Write-Host "[2/5] Python хамаарлуудыг суулгаж байна..." -ForegroundColor Yellow
& ".\.venv\Scripts\python.exe" -m pip install --quiet --upgrade pip
& ".\.venv\Scripts\python.exe" -m pip install --quiet -r requirements\dev.txt

if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "      .env үүслээ — DATABASE_URL-ээ шалгана уу!" -ForegroundColor Magenta
}

Write-Host "[3/5] Миграц ажиллуулж байна..." -ForegroundColor Yellow
& ".\.venv\Scripts\python.exe" manage.py migrate

Write-Host "[4/5] Демо өгөгдөл нэмэх үү? (y/N)" -ForegroundColor Yellow -NoNewline
$answer = Read-Host " "
if ($answer -eq "y") {
    & ".\.venv\Scripts\python.exe" manage.py seed_data --places 40 --reviews
}

# ---------------------------------------------------------------- Mobile
Set-Location (Join-Path $root "mobile")
Write-Host "`n[5/5] Flutter хамаарлуудыг татаж байна..." -ForegroundColor Yellow
flutter pub get

Set-Location $root
Write-Host "`n=== Бэлэн! ===" -ForegroundColor Green
Write-Host ""
Write-Host "Backend эхлүүлэх:" -ForegroundColor Cyan
Write-Host "  cd backend; .\.venv\Scripts\activate; python manage.py runserver"
Write-Host ""
Write-Host "Апп эхлүүлэх:" -ForegroundColor Cyan
Write-Host "  cd mobile; flutter run"
Write-Host ""
Write-Host "Админ хэрэглэгч үүсгэх:" -ForegroundColor Cyan
Write-Host "  cd backend; .\.venv\Scripts\python.exe manage.py createsuperuser"
