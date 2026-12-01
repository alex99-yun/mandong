# 사용: .\tools\pw.ps1 decrypt   (index.html -> src\index.src.html)
#       .\tools\pw.ps1 build     (src\index.src.html -> index.html)
# 비밀번호는 화면에 보이지 않게 입력받아 이 창 안에서만 쓴다.
param([Parameter(Mandatory)][ValidateSet('decrypt','build')][string]$Action)
$root = Split-Path $PSScriptRoot -Parent
$sec = Read-Host '비밀번호' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
try {
  $env:MANDONG_PW = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
  New-Item -ItemType Directory -Force (Join-Path $root 'src') | Out-Null
  if ($Action -eq 'decrypt') {
    node (Join-Path $root 'tools\decrypt.js') (Join-Path $root 'index.html') (Join-Path $root 'src\index.src.html')
  } else {
    node (Join-Path $root 'tools\build.js') (Join-Path $root 'src\index.src.html') (Join-Path $root 'index.html')
    if ($LASTEXITCODE -eq 0) { node (Join-Path $root 'tools\verify.js') (Join-Path $root 'index.html') }
  }
} finally {
  Remove-Item Env:MANDONG_PW -ErrorAction SilentlyContinue
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
}
