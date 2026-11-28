param(
    [ValidateRange(1024, 65435)]
    [int]$Port = 8000,
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot

try {
    $projectRoot = Split-Path -Parent $PSScriptRoot
    $python = Join-Path $projectRoot '.venv\Scripts\python.exe'
    $config = Join-Path $PSScriptRoot 'mkdocs.yml'
    if (-not (Test-Path -LiteralPath $python)) { throw 'Python not found in .venv. Install the project dependencies first.' }
    if (-not (Test-Path -LiteralPath $config)) { throw 'course/mkdocs.yml not found.' }

    # Match an explicit config argument, not just a Python/MkDocs process name.
    # Unknown processes (including relative config paths) are left running.
    $configArgument = '(?i)(?:^|\s)(?:-f|--config-file)(?:\s+|=)"?' +
        [regex]::Escape($config) + '"?(?=\s|$)'
    function Test-ProjectPreview([int]$ProcessId) {
        $processInfo = Get-CimInstance Win32_Process -Filter "ProcessId = $ProcessId" -ErrorAction SilentlyContinue
        return ($null -ne $processInfo -and
            $processInfo.CommandLine -match '(?i)(?:^|\s|[\\/])mkdocs(?:\.exe)?"?\s+serve(?:\s|$)' -and
            $processInfo.CommandLine -match $configArgument)
    }

    function Test-FreePort([int]$Candidate) {
        $probe = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $Candidate)
        try {
            $probe.Server.ExclusiveAddressUse = $true
            $probe.Start()
            return $true
        } catch [System.Net.Sockets.SocketException] {
            return $false
        } finally {
            $probe.Stop()
        }
    }

    $selectedPort = $null
    for ($candidate = $Port; $candidate -lt $Port + 100; $candidate++) {
        if (Test-FreePort $candidate) {
            $selectedPort = $candidate
            break
        }
        $listeners = @(Get-NetTCPConnection -LocalPort $candidate -State Listen -ErrorAction SilentlyContinue)
        $owners = @($listeners | Select-Object -ExpandProperty OwningProcess -Unique)
        if ($owners.Count -gt 0) {
            $foreignOwners = @($owners | Where-Object { -not (Test-ProjectPreview $_) })
            if ($foreignOwners.Count -gt 0) {
                Write-Host "Port $candidate belongs to another or unidentified process; trying the next port."
                continue
            }
            foreach ($ownerId in $owners) {
                # Recheck immediately before stopping, in case a PID was reused.
                if (Test-ProjectPreview $ownerId) {
                    Write-Host "Restarting this project's preview on port $candidate (PID $ownerId)..."
                    Stop-Process -Id $ownerId -ErrorAction Stop
                }
            }
            for ($attempt = 0; $attempt -lt 30; $attempt++) {
                if (Test-FreePort $candidate) { break }
                Start-Sleep -Milliseconds 100
            }
        }
        if (Test-FreePort $candidate) {
            $selectedPort = $candidate
            break
        }
    }
    if ($null -eq $selectedPort) { throw 'No available preview port in the requested 100-port range.' }

    # Keep MkDocs temporary output inside the workspace, away from system TEMP permissions.
    $previewTemp = Join-Path $projectRoot '.tmp\preview'
    New-Item -ItemType Directory -Force -Path $previewTemp | Out-Null
    $env:TEMP = $previewTemp
    $env:TMP = $previewTemp
    $env:NO_MKDOCS_2_WARNING = '1'

    Write-Host "Building and serving: http://127.0.0.1:$selectedPort/" -ForegroundColor Green
    Write-Host 'Keep this window open. Press Ctrl+C to stop. Click the launcher again to rebuild and restart.'
    $serveArgs = @('-m', 'mkdocs', 'serve', '--strict', '--config-file', $config,
        '--dev-addr', "127.0.0.1:$selectedPort")
    if (-not $NoBrowser) { $serveArgs += '--open' }
    & $python @serveArgs
    if ($LASTEXITCODE -ne 0) { throw "MkDocs exited with code $LASTEXITCODE. See the output above." }
} catch {
    Write-Host "ERROR: $_" -ForegroundColor Red
    exit 1
} finally {
    Pop-Location
}
