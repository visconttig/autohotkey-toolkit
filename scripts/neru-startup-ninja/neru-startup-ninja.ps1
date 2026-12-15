#requires -Version 5.1
#requires -RunAsAdministrator
<#
.SYNOPSIS
    Neru Startup Ninja v1.0.0 - bounded startup recovery for Neru on Windows.
.DESCRIPTION
    Run via the existing elevated, interactive Neru scheduled task.
    Retry startup only; after IPC readiness, wait for Neru to exit without
    restarting it. All runtime files live beside this script.
    Does not edit Neru configuration, other scripts or scheduled tasks.
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 4)] [int]$MaxAttempts = 4,
    [ValidateRange(1, 120)] [int]$RetryDelaySeconds = 15,
    [ValidateRange(5, 120)] [int]$ReadyTimeoutSeconds = 30,
    [string]$NeruExe = (Join-Path $env:LOCALAPPDATA 'Programs\neru\neru.exe')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$version = '1.0.0'
$log = Join-Path $PSScriptRoot 'neru-startup-ninja.log'
$stdoutLog = Join-Path $PSScriptRoot 'neru-startup-ninja.stdout.log'
$stderrLog = Join-Path $PSScriptRoot 'neru-startup-ninja.stderr.log'
$NeruExe = [IO.Path]::GetFullPath($NeruExe)
$neruDir = Split-Path -Parent $NeruExe
$sessionId = [Diagnostics.Process]::GetCurrentProcess().SessionId
$userSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $line = '{0:yyyy-MM-dd HH:mm:ss.fff zzz} [{1}] {2}' -f (Get-Date), $Level, $Message
    Add-Content -LiteralPath $log -Value $line -Encoding UTF8
}

function Test-NeruReady {
    # Use the real daemon IPC command, not simply the presence of neru.exe.
    # A separate, time-limited client avoids blocking the launcher forever.
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $NeruExe
    $info.Arguments = 'status'
    $info.WorkingDirectory = $neruDir
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $probe = [Diagnostics.Process]::new()
    $probe.StartInfo = $info
    try {
        if (-not $probe.Start()) { return $false }
        $out = $probe.StandardOutput.ReadToEndAsync()
        $err = $probe.StandardError.ReadToEndAsync()
        if (-not $probe.WaitForExit(3000)) {
            # Only terminate this short-lived status client, never another daemon.
            if (-not $probe.HasExited) { $probe.Kill() }
            $null = $probe.WaitForExit(2000)
            return $false
        }
        return ($probe.ExitCode -eq 0)
    }
    catch { return $false }
    finally { $probe.Dispose() }
}

function Find-NeruDaemon {
    # Ignore IPC clients such as the fixed indicator's `neru watch`.
    # If a matching process cannot be inspected, fail conservatively.
    $processes = Get-CimInstance -ClassName Win32_Process `
        -Filter "Name='neru.exe' AND SessionId=$sessionId" -OperationTimeoutSec 5
    foreach ($item in $processes) {
        if (-not $item.ExecutablePath -or -not $item.CommandLine) {
            $item
            continue
        }
        if ($item.ExecutablePath -ine $NeruExe) { continue }
        $command = $item.CommandLine.Trim()
        # Recognize the default executable invocation or explicit launch.
        # CommandLine may quote the full executable path or use a bare name.
        $prefix = '^(?:"[^"]+"|\S+)(?:\s+|$)'
        $arguments = [regex]::Replace($command, $prefix, '').Trim()
        if ($command.Trim('"') -ieq $NeruExe -or
            $arguments -eq '' -or
            $arguments -match '^(?:--\S+(?:\s+[^\s]+)?\s+)*launch(?:\s|$)') {
            $item
        }
    }
}

function Write-CaptureTail {
    foreach ($path in @($stdoutLog, $stderrLog)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        try {
            $lines = @(Get-Content -LiteralPath $path -Tail 60 -ErrorAction Stop)
            if ($lines.Count -gt 0) {
                Write-Log ('Captured tail: ' + (Split-Path -Leaf $path))
                foreach ($line in $lines) { Write-Log ('  ' + $line) 'OUTPUT' }
            }
        }
        catch { Write-Log ('Unable to read capture: ' + $_.Exception.Message) 'WARN' }
    }
}

function Invoke-NeruStartup {
    Write-Log "Neru Startup Ninja v$version; session=$sessionId; executable=$NeruExe"
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        if ($attempt -gt 1) { Start-Sleep -Seconds $RetryDelaySeconds }
        Write-Log "Attempt $attempt/$MaxAttempts"
        $daemon = $null
        $captureStarted = $false
        try {
            if (-not (Test-Path -LiteralPath $NeruExe -PathType Leaf)) {
                throw "Executable not available: $NeruExe"
            }
            if (Test-NeruReady) {
                Write-Log 'IPC already healthy; no duplicate launch.'
                return 0
            }
            $existing = @(Find-NeruDaemon)
            if ($existing.Count -gt 0) {
                $pids = ($existing | ForEach-Object { $_.ProcessId }) -join ', '
                Write-Log "Possible existing daemon PID(s): $pids; not starting a duplicate." 'WARN'
                continue
            }
            # The previous failed attempt's output is already in the main log.
            # These two files retain the latest attempt's complete console streams.
            $captureStarted = $true
            $daemon = Start-Process -FilePath $NeruExe -ArgumentList 'launch' `
                -WorkingDirectory $neruDir -WindowStyle Hidden -PassThru `
                -RedirectStandardOutput $stdoutLog -RedirectStandardError $stderrLog
            Write-Log "Launched PID $($daemon.Id)"
            $clock = [Diagnostics.Stopwatch]::StartNew()
            $ready = $false
            while ($clock.Elapsed.TotalSeconds -lt $ReadyTimeoutSeconds) {
                if ($daemon.HasExited) { break }
                if (Test-NeruReady) { $ready = $true; break }
                Start-Sleep -Seconds 1
            }
            if ($ready) {
                Write-Log ('IPC READY after {0:N1}s; startup complete; no further retries.' -f $clock.Elapsed.TotalSeconds)
                # Keep task ownership while Neru runs; no continuous watchdog.
                $daemon.WaitForExit()
                Write-Log "Neru stopped after readiness (exit=$($daemon.ExitCode)); not restarting."
                Write-CaptureTail
                return 0
            }
            if ($daemon.HasExited) {
                $daemon.WaitForExit()
                $code = $daemon.ExitCode
                Write-Log "Neru exited before IPC readiness (exit=$code)." 'WARN'
                Write-CaptureTail
                if ($code -eq 0) {
                    # A clean early exit could be an intentional quit. Do not revive it.
                    Write-Log 'Clean early exit; no automatic restart.' 'WARN'
                    return 0
                }
                continue
            }
            # Do not force-kill a live daemon: a slow startup is not proof of a hang.
            # Never start a second copy while this process is alive.
            Write-Log "IPC not ready after ${ReadyTimeoutSeconds}s; leaving live PID $($daemon.Id) untouched." 'WARN'
            Write-CaptureTail
            # A live process may still initialize. Preserve ownership and do not
            # exit/relaunch a task that owns a live daemon. This is not a watchdog.
            Write-Log 'Stopping startup retries because the launched process is still alive.' 'WARN'
            $daemon.WaitForExit()
            Write-Log "Neru stopped (exit=$($daemon.ExitCode)); not restarting."
            Write-CaptureTail
            return 0
        }
        catch {
            Write-Log ('Startup error: ' + $_.Exception.ToString()) 'ERROR'
            # If our child is alive, do not attempt a second launch or kill it.
            if ($null -ne $daemon -and -not $daemon.HasExited) {
                Write-Log 'Live child after exception; leaving it untouched and ending retries.' 'WARN'
                $daemon.WaitForExit()
                Write-CaptureTail
                return 0
            }
            if ($captureStarted) { Write-CaptureTail }
        }
        finally {
            if ($null -ne $daemon) { $daemon.Dispose() }
        }
    }
    Write-Log 'Startup attempts exhausted; IPC not verified.' 'ERROR'
    return 1
}

# One launcher per user/interactive session, in addition to Task Scheduler's
# IgnoreNew policy. This does not replace Neru's own singleton protection.
$mutex = [System.Threading.Mutex]::new($false, "Local\NeruStartupNinja-$userSid")
$locked = $false
$result = 1
try {
    try { $locked = $mutex.WaitOne(0) }
    catch [System.Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { $result = 0 }
    else { $result = Invoke-NeruStartup }
}
catch {
    try { Write-Log ('Launcher failure: ' + $_.Exception.ToString()) 'ERROR' }
    catch { Write-Error $_ -ErrorAction Continue }
    $result = 1
}
finally {
    if ($locked) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
exit $result
