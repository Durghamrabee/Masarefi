# Run once on your own Windows computer. Never paste credentials into chat.
$ErrorActionPreference = 'Stop'
$repo = 'Durghamrabee/Masarefi'
$environment = 'masarefi-release'
$alias = 'masarefi'
$folder = Join-Path $env:LOCALAPPDATA 'MasarefiSigning'
$keystore = Join-Path $folder 'masarefi-release.p12'
$cert = Join-Path $folder 'masarefi-certificate.der'
$fpFile = Join-Path $folder 'certificate-sha256.txt'

function Assert-Exit($message) { if ($LASTEXITCODE -ne 0) { throw $message } }
function Get-Password($prompt) {
    $secret = Read-Host $prompt -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr); $secret.Dispose() }
}
function Set-PrivateSecret($name, $value) {
    # Pass secret through stdin, not command-line arguments.
    $value | & gh secret set $name --repo $repo --env $environment
    Assert-Exit "Could not configure $name. Rerun using the SAME keystore."
}

try {
    foreach ($cmd in @('keytool','gh')) {
        if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
            throw "Missing $cmd. Install JDK 17+ and GitHub CLI, then rerun."
        }
    }
    & gh auth status --hostname github.com
    if ($LASTEXITCODE -ne 0) {
        & gh auth login --hostname github.com --web
        Assert-Exit 'GitHub authentication failed'
    }
    # The push workflow creates its environment automatically. If not present,
    # fail safely rather than placing the key at repository scope.
    $remoteJson = & gh secret list --repo $repo --env $environment --json name
    Assert-Exit 'Cannot read signing environment. Open the Actions run and verify masarefi-release exists.'
    $remoteNames = @($remoteJson | ConvertFrom-Json | ForEach-Object { $_.name })
    if (($remoteNames -contains 'MASAREFI_KEYSTORE_B64') -and -not (Test-Path $keystore)) {
        throw 'A signing key is already configured on GitHub. Recover the original local keystore; never create a replacement.'
    }
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    if (-not (Test-Path $keystore)) {
        $password = Get-Password 'Choose a new strong password (16+ printable ASCII characters)'
        if ($password.Length -lt 16 -or $password -notmatch '^[!-~]+$') {
            throw 'Use at least 16 printable ASCII characters, without spaces.'
        }
        $again = Get-Password 'Repeat the new password'
        if ($password -cne $again) { throw 'Passwords do not match' }
        $env:MASAREFI_TEMP_PASSWORD = $password
        & keytool -genkeypair -storetype PKCS12 -keystore $keystore -alias $alias -keyalg RSA -keysize 3072 -sigalg SHA256withRSA -validity 10000 -dname 'CN=Masarefi Release,O=Masarefi' '-storepass:env' MASAREFI_TEMP_PASSWORD '-keypass:env' MASAREFI_TEMP_PASSWORD
        Assert-Exit 'Key generation failed'
        Write-Host "Created encrypted keystore: $keystore"
    } else {
        $password = Get-Password 'Enter the ORIGINAL keystore password'
        if ($password -notmatch '^[!-~]+$') { throw 'Password must use printable ASCII without spaces' }
        $env:MASAREFI_TEMP_PASSWORD = $password
        Write-Host 'Reusing existing keystore; no replacement will be created.'
    }
    & keytool -exportcert -storetype PKCS12 -keystore $keystore -alias $alias -file $cert '-storepass:env' MASAREFI_TEMP_PASSWORD
    Assert-Exit 'Could not read certificate. Check the original password.'
    $fingerprint = (Get-FileHash -Algorithm SHA256 -Path $cert).Hash.ToLowerInvariant()
    if (Test-Path $fpFile) {
        $previous = (Get-Content $fpFile -Raw).Trim()
        if ($previous -ne $fingerprint) { throw 'Local signing certificate changed; refusing to overwrite identity.' }
    }
    Set-Content -Path $fpFile -Value $fingerprint -Encoding ascii
    Write-Host "Certificate SHA256: $fingerprint"
    Write-Host "Keep two secure backups of $keystore and remember the password."
    if ($remoteNames -contains 'MASAREFI_KEYSTORE_B64') {
        Write-Host 'Signing secrets already exist. Reconfiguration must use the exact ORIGINAL key.'
        if ((Read-Host 'Type REUSE only if you verified this is the original key') -cne 'REUSE') { throw 'Cancelled without changing secrets' }
    }
    if ((Read-Host 'Type CONFIGURE to upload the encrypted keystore and password to the private GitHub Actions environment') -cne 'CONFIGURE') { throw 'Cancelled without changing secrets' }
    $encoded = [Convert]::ToBase64String([IO.File]::ReadAllBytes($keystore))
    Set-PrivateSecret 'MASAREFI_STORE_PASSWORD' $password
    Set-PrivateSecret 'MASAREFI_KEY_PASSWORD' $password
    Set-PrivateSecret 'MASAREFI_KEY_ALIAS' $alias
    Set-PrivateSecret 'MASAREFI_CERT_SHA256' $fingerprint
    Set-PrivateSecret 'MASAREFI_KEYSTORE_B64' $encoded
    Write-Host 'Signing environment configured.'
    # The workflow is on a non-default branch, so retry its push-triggered run.
    $head = (& gh api "repos/$repo/branches/android-app" --jq '.commit.sha').Trim()
    Assert-Exit 'Could not read current branch revision'
    $runId = & gh api "repos/$repo/actions/runs?branch=android-app&head_sha=$head&per_page=100" --jq '[.workflow_runs[] | select(.name=="Masarefi signed release candidate" and .status=="completed" and .conclusion!="success")][0].id // empty'
    Assert-Exit 'Could not read release runs'
    if ($runId) {
        & gh run rerun $runId --repo $repo --failed
        Assert-Exit 'Secrets are configured; retry the failed signed release run from Actions.'
        Write-Host "Signed workflow retried: https://github.com/$repo/actions/runs/$runId"
    } else {
        Write-Host "Open https://github.com/$repo/actions and retry the signed release run if needed."
    }
} finally {
    Remove-Item Env:MASAREFI_TEMP_PASSWORD -ErrorAction SilentlyContinue
    Remove-Variable password,again,encoded -ErrorAction SilentlyContinue
}
