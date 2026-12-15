# Run on a trusted Windows PC with Java JDK 17+ and GitHub CLI.
# Private key is generated locally, outside the public repository.
$ErrorActionPreference = 'Stop'
$Repo = 'alekberqasimov/Games-Apk'
$Alias = 'traffic-police'
$Dir = Join-Path $env:USERPROFILE 'TrafficPoliceSigning'
$Key = Join-Path $Dir 'traffic-police.p12'
$Cert = Join-Path $Dir 'traffic-police.cer'
$FingerprintPath = Join-Path $Dir 'certificate.sha256'
$Names = @('TRAFFIC_POLICE_KEY_ALIAS','TRAFFIC_POLICE_KEY_PASSWORD','TRAFFIC_POLICE_KEYSTORE_BASE64','TRAFFIC_POLICE_CERT_SHA256')
$Gh = (Get-Command gh -ErrorAction Stop).Source
$Keytool = (Get-Command keytool -ErrorAction Stop).Source
& $Gh auth status
if ($LASTEXITCODE -ne 0) { throw 'Log in first: gh auth login' }
$existingJson = & $Gh secret list --repo $Repo --app actions --json name
if ($LASTEXITCODE -ne 0) { throw 'Cannot list repository Actions secrets.' }
$existing = @($existingJson | ConvertFrom-Json | ForEach-Object { $_.name })
$present = @($Names | Where-Object { $existing -contains $_ })
if ($present.Count -eq $Names.Count) {
    Write-Host 'Signing secrets already exist. No changes made. Keep your original keystore and password.'
    exit 0
}
if ($present.Count -gt 0 -and -not (Test-Path $Key)) {
    throw 'Some signing secrets already exist. Refusing to generate a replacement key. Restore the original keystore first.'
}
New-Item -ItemType Directory -Path $Dir -Force | Out-Null
$secure = Read-Host 'Enter a strong signing password (16+ printable ASCII characters; save it securely)' -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try {
    $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
}
if ($password.Length -lt 16 -or $password -notmatch '^[\x21-\x7E]+$') { throw 'Use 16+ printable ASCII characters without spaces.' }
$env:TRAFFIC_POLICE_SETUP_PASSWORD = $password
function Set-RepoSecret([string]$Name, [string]$Value) {
    # Redirect exact bytes to gh stdin; never put a secret on the command line.
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $Gh
    $info.Arguments = "secret set $Name --repo $Repo --app actions"
    $info.UseShellExecute = $false
    $info.RedirectStandardInput = $true
    $proc = [System.Diagnostics.Process]::Start($info)
    try {
        $proc.StandardInput.Write($Value)
        $proc.StandardInput.Close()
        $proc.WaitForExit()
        if ($proc.ExitCode -ne 0) { throw "Failed to set $Name. Preserve the key and rerun." }
    } finally { $proc.Dispose() }
}
try {
    if (-not (Test-Path $Key)) {
        & $Keytool -genkeypair -storetype PKCS12 -keystore $Key -alias $Alias -keyalg RSA -keysize 3072 -validity 10950 -dname 'CN=Traffic Police Simulator' -storepass:env TRAFFIC_POLICE_SETUP_PASSWORD -keypass:env TRAFFIC_POLICE_SETUP_PASSWORD
        if ($LASTEXITCODE -ne 0) { throw 'Key creation failed.' }
    }
    & $Keytool -exportcert -storetype PKCS12 -keystore $Key -alias $Alias -file $Cert -storepass:env TRAFFIC_POLICE_SETUP_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read certificate. Check password and original keystore.' }
    $fingerprint = (Get-FileHash -Algorithm SHA256 $Cert).Hash.ToLowerInvariant()
    if (Test-Path $FingerprintPath) {
        $original = (Get-Content $FingerprintPath -Raw).Trim()
        if ($original -ne $fingerprint) { throw 'Certificate changed. Refusing signing-key rotation.' }
    }
    Set-Content -Path $FingerprintPath -Value $fingerprint -Encoding ascii
    $key64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($Key))
    Set-RepoSecret 'TRAFFIC_POLICE_KEY_ALIAS' $Alias
    Set-RepoSecret 'TRAFFIC_POLICE_KEY_PASSWORD' $password
    Set-RepoSecret 'TRAFFIC_POLICE_KEYSTORE_BASE64' $key64
    Set-RepoSecret 'TRAFFIC_POLICE_CERT_SHA256' $fingerprint
    Write-Host "Signing configured. Certificate SHA-256: $fingerprint"
    Write-Host "BACK UP $Key and the password securely, separately. Never commit or share them."
} finally {
    Remove-Item Env:TRAFFIC_POLICE_SETUP_PASSWORD -ErrorAction SilentlyContinue
    $password = $null
    $key64 = $null
    $secure.Dispose()
}
