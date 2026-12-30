# Pester 5 tests of install/install.ps1.in (design/easy-install.md section
# 9.2, P1-P6, and R4 for install.ps1). The template is rendered with test
# values and its functions are loaded without its last line, the call of the
# entry point; wsl.exe, Start-Process, powercfg.exe and the probes of the
# session (elevation, language mode, Windows build) are mocked. Nothing here
# enables WSL, installs a distro or changes a Windows setting.
#
#   Invoke-Pester -Path tests/install/install.Tests.ps1 -Output Detailed
#
# Run on windows-latest by .github/workflows/installers.yml, under Windows
# PowerShell 5.1 and PowerShell 7.

BeforeAll {
    $template = Join-Path $PSScriptRoot '..\..\install\install.ps1.in'
    $text = [System.IO.File]::ReadAllText($template)
    $values = @{
        '@AWP_VERSION@' = '0.12.0'; '@AWP_TAG@' = 'v0.12.0'
        '@AWP_COMMIT@' = '0123456789abcdef0123456789abcdef01234567'
        '@AWP_TARBALL_SHA256@' = ('a' * 64); '@AWP_INSTALL_SH_SHA256@' = ('b' * 64)
    }
    foreach ($k in $values.Keys) { $text = $text.Replace($k, $values[$k]) }
    $script:Rendered = $text
    $script:TemplateBytes = [System.IO.File]::ReadAllBytes($template)
    $lines = $text.TrimEnd() -split "`n"
    $script:LastLine = $lines[-1]
    $body = ($lines[0..($lines.Count - 2)]) -join "`n"
    . ([scriptblock]::Create($body))

    # Pester mocks only commands that exist: off Windows (a local run), give
    # it something to mock.
    foreach ($n in 'wsl.exe', 'powercfg.exe') {
        if (-not (Get-Command $n -ErrorAction SilentlyContinue)) {
            New-Item -Path "function:global:$n" -Value { $global:LASTEXITCODE = 0 } | Out-Null
        }
    }
    if (-not $env:SystemRoot) { $env:SystemRoot = 'C:\Windows' }
    # The script starts wsl.exe and powercfg.exe by their full path
    # (Get-AwpSystemExe); a test that mocks them by name mocks that too.
    function Use-ProgramNames { Mock Get-AwpSystemExe { $Name } }

    function New-TestState {
        param([switch]$Yes, [switch]$DryRun, [string]$Project = '', [string[]]$AutoWpArgs = @())
        $script:AwpState = [pscustomobject]@{
            Release = (Get-AwpRelease); Yes = [bool]$Yes; DryRun = [bool]$DryRun; Distro = 'autowp'
            Project = $Project; AutoWpArgs = $AutoWpArgs; GitName = ''; GitEmail = ''
            KeepWindowsAccess = $false; KeepAwake = $false; NoIdleShutdown = $false; AllowUntested = $false
            Uninstall = $false; RemoveDistro = $false
            Done = (New-Object System.Collections.ArrayList); Changed = (New-Object System.Collections.ArrayList)
            Next = (New-Object System.Collections.ArrayList); Log = ''; OptionText = ''; StartedAsFile = ''
        }
    }

    # The answers of a fake wsl.exe: $script:Wsl maps the first argument(s)
    # to an exit code and output lines; every call is recorded.
    function Set-FakeWsl([hashtable]$Answers) {
        $script:Wsl = $Answers
        $script:WslCalls = New-Object System.Collections.ArrayList
    }
}

Describe 'P3: the script as text' {
    It 'is ASCII only, without a BOM' {
        $script:TemplateBytes[0..2] -join ',' | Should -Not -Be '239,187,191'
        ($script:TemplateBytes | Where-Object { $_ -gt 127 }).Count | Should -Be 0
    }
    It 'parses as a script block, param() first, no #Requires, no using' {
        $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($script:Rendered, [ref]$null, [ref]$errors)
        $errors.Count | Should -Be 0
        $ast.ParamBlock | Should -Not -BeNullOrEmpty
        $ast.ScriptRequirements | Should -BeNullOrEmpty
        $ast.UsingStatements.Count | Should -Be 0
        { [scriptblock]::Create($script:Rendered) } | Should -Not -Throw
    }
    It 'ends with the one call of the entry point, in braces' {
        $script:LastLine | Should -Match '^& \{ Invoke-AwpInstaller .*\}$'
    }
}

Describe 'R4: a cut download runs nothing' {
    BeforeAll {
        function Assert-FunctionsOnly([string]$Text, [string]$Because) {
            $errors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseInput($Text, [ref]$null, [ref]$errors)
            if ($errors.Count -gt 0) { return }
            foreach ($st in $ast.EndBlock.Statements) {
                $st | Should -BeOfType ([System.Management.Automation.Language.FunctionDefinitionAst]) -Because $Because
            }
        }
    }
    It 'at every line, a cut text is a parse error or functions only' {
        $lines = $script:Rendered.TrimEnd() -split "`n"
        for ($n = 0; $n -lt $lines.Count; $n++) {
            $cut = if ($n -eq 0) { '' } else { ($lines[0..($n - 1)]) -join "`n" }
            Assert-FunctionsOnly $cut "cut after line $n"
        }
    }
    It 'at every character of the last line, the call does not run' {
        $text = $script:Rendered.TrimEnd()
        $start = $text.LastIndexOf("`n") + 1
        for ($i = $start; $i -lt $text.Length; $i++) {
            Assert-FunctionsOnly $text.Substring(0, $i) "cut at character $i"
        }
    }
}

Describe 'P1: enabling WSL' {
    BeforeEach {
        New-TestState -Yes
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
        Mock Start-WslInteractive { 0 }
    }
    It 'not elevated: only wsl.exe --install --no-distribution, through RunAs; a refusal returns 1 and nothing else' {
        Mock Test-WslPresent { $false }
        Mock Test-Elevated { $false }
        Mock Start-Process { throw 'The operation was canceled by the user.' }
        $e = { Enable-AwpWsl } | Should -Throw -PassThru
        $e.Exception.Data['AwpCode'] | Should -Be 1
        # The elevated program is System32's wsl.exe, by its full path.
        $wsl = [System.IO.Path]::Combine($env:SystemRoot, 'System32', 'wsl.exe')
        Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter {
            $FilePath -eq $wsl -and ($ArgumentList -join ' ') -eq '--install --no-distribution' -and $Verb -eq 'RunAs'
        }
        Should -Invoke Start-WslInteractive -Times 0
        $script:AwpState.Changed.Count | Should -Be 0
    }
    It 'accepted, WSL still absent: a restart is needed, code 10' {
        Mock Test-WslPresent { $false }
        Mock Test-Elevated { $false }
        Mock Start-Process { [pscustomobject]@{ ExitCode = 0 } }
        Enable-AwpWsl | Should -Be 10
        $script:AwpState.Changed | Should -Contain 'wsl enabled (wsl --install --no-distribution)'
    }
    It 'accepted, WSL then present (the feature was on): goes on, code 0' {
        $global:AwpTestCalls = 0
        Mock Test-WslPresent { $global:AwpTestCalls++; $global:AwpTestCalls -gt 1 }
        Mock Test-Elevated { $false }
        Mock Start-Process { [pscustomobject]@{ ExitCode = 0 } }
        Enable-AwpWsl | Should -Be 0
    }
    It 'elevated: the command is run directly' {
        Mock Test-WslPresent { $false }
        Mock Test-Elevated { $true }
        Mock Start-Process { }
        Enable-AwpWsl | Should -Be 10
        Should -Invoke Start-Process -Times 0
        Should -Invoke Start-WslInteractive -Times 1 -ParameterFilter { ($Arguments -join ' ') -eq '--install --no-distribution' }
    }
    It 'present: nothing is enabled' {
        Mock Test-WslPresent { $true }
        Mock Get-WslVersion { [version]'2.6.1' }
        Mock Start-Process { }
        Enable-AwpWsl | Should -Be 0
        Should -Invoke Start-Process -Times 0
        Should -Invoke Start-WslInteractive -Times 0
    }
    It 'a distro that exists is not installed again' {
        Mock Test-AwpDistro { $true }
        Mock Invoke-Wsl {
            $a = $Arguments -join ' '
            if ($a -like '*cat /etc/os-release') { return [pscustomobject]@{ Code = 0; Out = @('ID=ubuntu') } }
            if ($a -like '*id -u') { return [pscustomobject]@{ Code = 0; Out = @('1000') } }
            return [pscustomobject]@{ Code = 0; Out = @() }
        }
        Install-AwpDistro | Should -Be 0
        Should -Invoke Invoke-Wsl -Times 0 -ParameterFilter { $Arguments[0] -eq '--install' }
    }
}

Describe 'P2: no exit on the piped path' {
    It 'returns, with the code in $LASTEXITCODE' {
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
        Invoke-AwpInstaller -Version
        $LASTEXITCODE | Should -Be 0
        Mock Get-AwpLanguageMode { 'ConstrainedLanguage' }
        Invoke-AwpInstaller
        $LASTEXITCODE | Should -Be 3
    }
}

Describe 'P4: the opt-in Windows settings' {
    BeforeEach {
        New-TestState -Yes
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
        $env:USERPROFILE = $TestDrive
        Use-ProgramNames
    }
    It 'without the switches: no powercfg and no .wslconfig' {
        $env:PROCESSOR_ARCHITECTURE = 'AMD64'
        Mock Get-AwpWindowsBuild { 26100 }
        Mock Enable-AwpWsl { 0 }
        Mock Test-WslPresent { $true }
        Mock Install-AwpDistro { 0 }
        Mock Invoke-AwpInDistro { 0 }
        Mock Invoke-Wsl { [pscustomobject]@{ Code = 0; Out = @() } }
        Mock powercfg.exe { }
        @(Invoke-AwpSteps)[-1] | Should -Be 0
        Should -Invoke powercfg.exe -Times 0
        Test-Path (Join-Path $TestDrive '.wslconfig') | Should -BeFalse
    }
    It '-KeepAwake: the old values are in the changes' {
        Mock powercfg.exe { $global:LASTEXITCODE = 0; if ($args[0] -eq '/query') { '    Current AC Power Setting Index: 0x00000708' } }
        Set-AwpKeepAwake
        ($script:AwpState.Changed -join "`n") | Should -Match 'standby-timeout-ac 0 \(was 1800s\)'
        Should -Invoke powercfg.exe -ParameterFilter { $args[0] -eq '/change' }
    }
    It '-NoIdleShutdown: the other lines of .wslconfig are kept' {
        $file = Join-Path $TestDrive '.wslconfig'
        [System.IO.File]::WriteAllText($file, "[wsl2]`r`nmemory=16GB`r`n[general]`r`ninstanceIdleTimeout=60000`r`n# mine`r`n")
        Mock Get-WslVersion { [version]'2.6.1' }
        Mock Invoke-Wsl { [pscustomobject]@{ Code = 0; Out = @() } }
        Set-AwpNoIdleShutdown
        $got = [System.IO.File]::ReadAllText($file)
        $got | Should -Be "[wsl2]`r`nmemory=16GB`r`n[general]`r`ninstanceIdleTimeout=-1`r`n# mine`r`n"
        $script:AwpState.Changed | Should -Contain '.wslconfig instanceIdleTimeout -1 (was 60000)'
        Should -Invoke Invoke-Wsl -Times 1 -ParameterFilter { $Arguments[0] -eq '--shutdown' }
    }
    It '-NoIdleShutdown: no wsl --shutdown when the value is there already' {
        $file = Join-Path $TestDrive '.wslconfig'
        [System.IO.File]::WriteAllText($file, "[general]`r`ninstanceIdleTimeout=-1`r`n")
        Mock Get-WslVersion { [version]'2.6.1' }
        Mock Invoke-Wsl { [pscustomobject]@{ Code = 0; Out = @() } }
        Set-AwpNoIdleShutdown
        Should -Invoke Invoke-Wsl -Times 0 -ParameterFilter { $Arguments[0] -eq '--shutdown' }
        $script:AwpState.Changed.Count | Should -Be 0
    }
    It '-NoIdleShutdown -Project: the workshop just launched is not stopped' {
        Remove-Item (Join-Path $TestDrive '.wslconfig') -Force -ErrorAction SilentlyContinue
        $script:AwpState.Project = 'p'
        Mock Get-WslVersion { [version]'2.6.1' }
        Mock Invoke-Wsl { [pscustomobject]@{ Code = 0; Out = @() } }
        Set-AwpNoIdleShutdown
        Should -Invoke Invoke-Wsl -Times 0 -ParameterFilter { $Arguments[0] -eq '--shutdown' }
        $script:AwpState.Changed | Should -Contain '.wslconfig instanceIdleTimeout -1 (was unset)'
        ($script:AwpState.Next -join "`n") | Should -Match 'wsl --shutdown'
    }
    It 'Set-IniValue adds the section when it is missing' {
        (Set-IniValue "[wsl2]`r`nswap=0" 'general' 'instanceIdleTimeout' '-1').Text |
            Should -Be "[wsl2]`r`nswap=0`r`n[general]`r`ninstanceIdleTimeout=-1`r`n"
    }
}

Describe 'P5: inside the distro' {
    BeforeEach {
        New-TestState -Yes
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
        Use-ProgramNames
    }
    It 'decodes a UTF-16 listing' {
        $utf16 = "a`0u`0t`0o`0w`0p`0"
        (ConvertFrom-WslText @($utf16))[0] | Should -Be 'autowp'
        Mock wsl.exe { $global:LASTEXITCODE = 0; "U`0b`0u`0n`0t`0u`0", "a`0u`0t`0o`0w`0p`0" }
        Test-AwpDistro 'autowp' | Should -BeTrue
        Test-AwpDistro 'other' | Should -BeFalse
    }
    It 'a wrong digest returns 4, and bash is not started' {
        Mock Start-WslInteractive { 0 }
        Mock Invoke-Wsl {
            $a = $Arguments -join ' '
            if ($a -like '*mktemp*') { return [pscustomobject]@{ Code = 0; Out = @('.awp-install.abc123') } }
            if ($a -like '*sha256sum*') { return [pscustomobject]@{ Code = 0; Out = @(('c' * 64) + '  .awp-install.abc123/install.sh') } }
            return [pscustomobject]@{ Code = 0; Out = @() }
        }
        $e = { Invoke-AwpInDistro @() } | Should -Throw -PassThru
        $e.Exception.Data['AwpCode'] | Should -Be 4
        Should -Invoke Start-WslInteractive -Times 0
    }
    It 'the right digest runs install.sh --wsl with plain arguments, none holding a quote' {
        $script:AwpState.GitName = 'A Person'
        Mock Start-WslInteractive { 0 }
        Mock Invoke-Wsl -ParameterFilter { -not $Interactive } {
            $a = $Arguments -join ' '
            if ($a -like '*mktemp*') { return [pscustomobject]@{ Code = 0; Out = @('.awp-install.abc123') } }
            if ($a -like '*sha256sum*') { return [pscustomobject]@{ Code = 0; Out = @(('b' * 64) + '  .awp-install.abc123/install.sh') } }
            return [pscustomobject]@{ Code = 0; Out = @() }
        }
        Invoke-AwpInDistro @() | Should -Be 0
        Should -Invoke Start-WslInteractive -Times 1 -ParameterFilter {
            ($Arguments -join '|') -eq '-d|autowp|--cd|~|--exec|bash|.awp-install.abc123/install.sh|--wsl|--yes|--git-name|A Person'
        }
        # Every Linux command is started with --exec, none through the shell
        # of the distro, and the download refuses a redirect off HTTPS.
        Should -Invoke Invoke-Wsl -ParameterFilter { $Arguments -contains '--' } -Times 0
        Should -Invoke Invoke-Wsl -ParameterFilter { $Arguments -contains 'curl' -and ($Arguments -join ' ') -like '*--proto-redir =https*' } -Times 1
        { Invoke-Wsl -Interactive -Arguments @('-d', 'autowp', '--', 'echo', 'a"b') } | Should -Throw
    }
    It 'quotes an argument with a space for the command line' {
        ConvertTo-WinArg 'A Person' | Should -Be '"A Person"'
        ConvertTo-WinArg 'plain' | Should -Be 'plain'
        ConvertTo-WinArg 'C:\a b\' | Should -Be '"C:\a b\\"'
    }
}

Describe 'the programs of Windows, by full path' {
    It 'Get-AwpSystemExe names System32 (Sysnative from a 32-bit PowerShell)' {
        $dir = if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) { 'Sysnative' } else { 'System32' }
        Get-AwpSystemExe 'wsl.exe' | Should -Be ([System.IO.Path]::Combine($env:SystemRoot, $dir, 'wsl.exe'))
        Get-AwpSystemExe 'powercfg.exe' | Should -Be ([System.IO.Path]::Combine($env:SystemRoot, $dir, 'powercfg.exe'))
        if ($IsWindows -or $PSVersionTable.PSVersion.Major -lt 6) {
            Get-AwpSystemExe 'wsl.exe' | Should -BeLike '*\System*\wsl.exe'
        }
    }
    It 'Invoke-Wsl starts the full path' {
        New-TestState
        Mock Get-AwpSystemExe { 'fake-wsl.exe' }
        New-Item -Path 'function:global:fake-wsl.exe' -Value { $global:LASTEXITCODE = 0; 'from the full path' } | Out-Null
        try {
            (Invoke-Wsl -Arguments @('--status')).Out[0] | Should -Be 'from the full path'
            Should -Invoke Get-AwpSystemExe -ParameterFilter { $Name -eq 'wsl.exe' }
        } finally {
            Remove-Item function:global:fake-wsl.exe
        }
    }
}

Describe 'the resume command (section 7.3)' {
    It 'keeps every option that changes the resumed run, quoted' {
        $t = Get-AwpOptionText -Switches @{ Yes = $true; NoIdleShutdown = $true } -Distro 'awp2' -Project 'p' `
            -AutoWpArgs '--c', '--harness', 'opencode' -GitName "Ann O'Brien" -GitEmail 'ann@example.invalid' -Log 'C:\l o g.txt'
        $t | Should -Be (" -Yes -NoIdleShutdown -Distro 'awp2' -Project 'p' -AutoWpArgs '--c','--harness','opencode'" +
            " -GitName 'Ann O''Brien' -GitEmail 'ann@example.invalid' -Log 'C:\l o g.txt'")
        # The text parses back into the same values.
        $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseInput("& x$t", [ref]$null, [ref]$errors)
        $errors.Count | Should -Be 0
    }
    It 'is in the command printed for the restart' {
        New-TestState
        $script:AwpState.OptionText = " -GitName 'A Person'"
        $script:AwpState.StartedAsFile = 'C:\x\install.ps1'
        Get-AwpResumeCommand | Should -Be "powershell -NoProfile -ExecutionPolicy Bypass -Command `"& 'C:\x\install.ps1' -GitName 'A Person'; exit ```$LASTEXITCODE`""
        # An array and a $ survive the outer double quotes.
        $script:AwpState.OptionText = " -Project 'p' -AutoWpArgs '--c','--harness','none' -GitName 'A `$x'"
        $c = Get-AwpResumeCommand
        $c | Should -BeLike '*-AutoWpArgs ''--c'',''--harness'',''none''*'
        $c.Contains('-GitName ''A `$x''') | Should -BeTrue
        # What the outer PowerShell hands to powershell.exe: the inner text.
        $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($c, [ref]$null, [ref]$errors)
        $errors.Count | Should -Be 0
        $arg = $ast.EndBlock.Statements[0].PipelineElements[0].CommandElements[-1].SafeGetValue()
        $arg | Should -Be "& 'C:\x\install.ps1' -Project 'p' -AutoWpArgs '--c','--harness','none' -GitName 'A `$x'; exit `$LASTEXITCODE"
    }
}

Describe 'the values passed into the distro' {
    It 'shell text in -GitName is accepted: it is never given to a shell' {
        { Test-AwpOptionValues -Distro 'autowp' -GitName 'A $(id); `b` O''Brien' -GitEmail 'a@example.invalid' } | Should -Not -Throw
    }
    It 'a double quote, a newline or a bad distro name is a usage error, 2' {
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
        Invoke-AwpInstaller -GitName 'a"b'
        $LASTEXITCODE | Should -Be 2
        Invoke-AwpInstaller -GitName "a`nb"
        $LASTEXITCODE | Should -Be 2
        Invoke-AwpInstaller -GitEmail 'not an address'
        $LASTEXITCODE | Should -Be 2
        Invoke-AwpInstaller -Distro 'a b'
        $LASTEXITCODE | Should -Be 2
        Invoke-AwpInstaller -Project 'p' -AutoWpArgs '--c', '--harness', "none`r"
        $LASTEXITCODE | Should -Be 2
    }
}

Describe 'P6: policies and the transcript' {
    It 'a language mode other than FullLanguage returns 3, and the transcript is stopped' {
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
        Mock Get-AwpLanguageMode { 'ConstrainedLanguage' }
        Invoke-AwpInstaller
        $LASTEXITCODE | Should -Be 3
        Mock Get-AwpLanguageMode { 'FullLanguage' }
        Mock Get-AwpWindowsBuild { 19045 }
        Invoke-AwpInstaller
        $LASTEXITCODE | Should -Be 3
        # The failed run's transcript was stopped: none is running now.
        { Stop-Transcript } | Should -Throw
    }
    It '-Project without the language or the harness is a usage error, 2' {
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
        Invoke-AwpInstaller -Project 'p' -AutoWpArgs '--driver', 'rmf'
        $LASTEXITCODE | Should -Be 2
    }
}
