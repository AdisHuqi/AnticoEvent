# Resize assets to create 2.0x and 3.0x variants
# Usage: run from project root in PowerShell: .\scripts\resize_assets.ps1

if (-not (Get-Command magick -ErrorAction SilentlyContinue)) {
  Write-Host "ImageMagick 'magick' not found. Install from https://imagemagick.org/ and ensure 'magick' is in PATH." -ForegroundColor Red
  exit 1
}

$srcDir = "assets/images"
$dst2 = Join-Path $srcDir "2.0x"
$dst3 = Join-Path $srcDir "3.0x"

# Ensure target dirs exist
New-Item -ItemType Directory -Force -Path $dst2 | Out-Null
New-Item -ItemType Directory -Force -Path $dst3 | Out-Null

# Files to process (ignore files already in 2.0x/3.0x)
$files = Get-ChildItem $srcDir -File -Include *.jpg,*.jpeg,*.png | Where-Object {
  $_.DirectoryName -notmatch '\\2\.0x$' -and $_.DirectoryName -notmatch '\\3\.0x$'
}

if (-not $files) {
  Write-Host "No image files found in $srcDir" -ForegroundColor Yellow
  exit 0
}

foreach ($f in $files) {
  $out2 = Join-Path $dst2 $f.Name
  $out3 = Join-Path $dst3 $f.Name

  # Resize preserving aspect ratio into the box (max width x height)
  magick "$($f.FullName)" -resize 1200x800 "$out2"
  magick "$($f.FullName)" -resize 1800x1200 "$out3"

  Write-Host "Created: $out2`n         $out3"
}

Write-Host "Done creating 2.0x/3.0x variants." -ForegroundColor Green
