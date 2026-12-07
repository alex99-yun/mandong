# 사용: .\tools\pw.ps1 decrypt   (index.html -> src\index.src.html)
#       .\tools\pw.ps1 build     (src\index.src.html -> index.html)
#       .\tools\pw.ps1 change    (비밀번호를 새것으로 바꿔 다시 빌드. 이미 연 기기들도 새 비밀번호를 다시 넣어야 한다)
# 비밀번호는 화면에 보이지 않게 입력받아 이 창 안에서만 쓴다.
param([Parameter(Mandatory)][ValidateSet('decrypt','build','change')][string]$Action)
$root = Split-Path $PSScriptRoot -Parent
$srcFile = Join-Path $root 'src\index.src.html'
$outFile = Join-Path $root 'index.html'
function Read-Secret([string]$Prompt) {
  $sec = Read-Host $Prompt -AsSecureString
  $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
  try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
  finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}
try {
  New-Item -ItemType Directory -Force (Join-Path $root 'src') | Out-Null
  if ($Action -eq 'decrypt') {
    $env:MANDONG_PW = Read-Secret '비밀번호'
    node (Join-Path $root 'tools\decrypt.js') $outFile $srcFile
  } elseif ($Action -eq 'build') {
    $env:MANDONG_PW = Read-Secret '비밀번호'
    node (Join-Path $root 'tools\build.js') $srcFile $outFile
    if ($LASTEXITCODE -eq 0) { node (Join-Path $root 'tools\verify.js') $outFile }
  } else {
    # 원본이 없으면 지금 비밀번호로 먼저 푼다.
    if (-not (Test-Path $srcFile)) {
      $env:MANDONG_PW = Read-Secret '지금 비밀번호'
      node (Join-Path $root 'tools\decrypt.js') $outFile $srcFile
      if ($LASTEXITCODE -ne 0) { return }
    }
    # 빌드와 같은 방식(앞뒤 공백 제거, 소문자)으로 맞춰서 두 번 입력이 같은지 본다.
    $new = (Read-Secret '새 비밀번호').Trim().ToLower()
    $again = (Read-Secret '새 비밀번호 한 번 더').Trim().ToLower()
    if (-not $new) { Write-Host '비밀번호가 비어 있습니다. 바꾸지 않았습니다.'; return }
    if ($new -cne $again) { Write-Host '두 번 입력한 비밀번호가 서로 다릅니다. 바꾸지 않았습니다.'; return }
    $env:MANDONG_PW = $new
    $env:MANDONG_CHANGE_PW = '1'
    node (Join-Path $root 'tools\build.js') $srcFile $outFile
    if ($LASTEXITCODE -eq 0) {
      node (Join-Path $root 'tools\verify.js') $outFile
      Write-Host '비밀번호를 바꿨습니다. 이미 열어 둔 기기에서도 새 비밀번호를 다시 입력해야 합니다.'
    }
  }
} finally {
  Remove-Item Env:MANDONG_PW -ErrorAction SilentlyContinue
  Remove-Item Env:MANDONG_CHANGE_PW -ErrorAction SilentlyContinue
  $new = $null; $again = $null
}
