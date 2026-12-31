# Adds policy.md to what each AI tool reads at the start of every session, for the current user.
#
# Also has Windows do this again every day ("update"), with the latest policy.md but the copy of
# this script saved now, so that it never runs new code from GitHub.
& {
    $ErrorActionPreference = 'Stop'
    [Net.ServicePointManager]::SecurityProtocol = 'Tls12'

    $url = 'https://raw.githubusercontent.com/ejhonglab/llm-policies/main'
    $policy = "$(Invoke-RestMethod "$url/policy.md")".Trim()
    if (-not $policy.StartsWith('# ')) { throw "Not a policy: $url/policy.md" }

    function Write-Text($path, $text, $tool) {
        $path = Join-Path $HOME $path
        if ((Test-Path $path) -and [IO.File]::ReadAllText($path) -ceq $text + "`n") {
            Write-Host "Up to date: $path ($tool)"
            return
        }
        New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
        # (Set-Content would add a byte order mark in Windows PowerShell)
        [IO.File]::WriteAllText($path, $text + "`n")
        Write-Host "Installed:  $path ($tool)"
    }

    # For tools that read one file, which may have instructions of the user in it. Replaces what
    # a previous run added.
    function Add-Text($path, $text, $tool) {
        $full = Join-Path $HOME $path
        $rest = ''
        if (Test-Path $full) { $rest = [IO.File]::ReadAllText($full) }

        $start = '<!-- llm-policies start -->'
        $end = '<!-- llm-policies end -->'
        $rest = ($rest -replace "(?s)$start.*?$end", '').Trim()
        if ($rest) { $rest += "`n`n" }
        Write-Text $path "$rest$start`n$text`n$end" $tool
    }

    # For tools that read every file in a folder.
    Write-Text '.claude/rules/llm-policies.md' $policy 'Claude Code'
    Write-Text '.grok/rules/llm-policies.md' $policy 'Grok Build'
    Write-Text '.copilot/instructions/llm-policies.instructions.md' "---`napplyTo: `"**`"`n---`n$policy" 'Copilot'

    Add-Text '.gemini/GEMINI.md' $policy 'Gemini CLI, Antigravity'
    Add-Text '.codex/AGENTS.md' $policy 'Codex'
    # Codex reads this instead, if it exists.
    $override = '.codex/AGENTS.override.md'
    if ((Test-Path "$HOME/$override") -and (Get-Item "$HOME/$override").Length) {
        Add-Text $override $policy 'Codex'
    }

    if ($args[0] -ne 'update') {
        Write-Text '.llm-policies/install.ps1' "$(Invoke-RestMethod "$url/install.ps1")".Trim() 'for daily updates'
        $arguments = '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass ' +
            "-File `"$(Join-Path $HOME '.llm-policies/install.ps1')`" update"
        $task = @{
            TaskName = 'llm-policies'
            Action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arguments
            Trigger = New-ScheduledTaskTrigger -Daily -At '12:00'
            # (if the computer was off then, runs once it is on)
            Settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries
        }
        Register-ScheduledTask @task -Force | Out-Null
        Write-Host "Will update these files daily from $url/policy.md"
        Write-Host "(with the scheduled task llm-policies, for $HOME)"
        Write-Host 'AI tools that are already open may need to be restarted for this to take effect.'
        Write-Host '(or run /compact in Claude Code, or /memory refresh in Gemini CLI)'
    }
} @args
