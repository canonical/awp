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
        Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter {
            $FilePath -eq 'wsl.exe' -and ($ArgumentList -join ' ') -eq '--install --no-distribution' -and $Verb -eq 'RunAs'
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
    It 'Set-IniValue adds the section when it is missing' {
        (Set-IniValue "[wsl2]`r`nswap=0" 'general' 'instanceIdleTimeout' '-1').Text |
            Should -Be "[wsl2]`r`nswap=0`r`n[general]`r`ninstanceIdleTimeout=-1`r`n"
    }
}

Describe 'P5: inside the distro' {
    BeforeEach {
        New-TestState -Yes
        $env:AWP_INSTALL_STATE_DIR = $TestDrive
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
            ($Arguments -join '|') -eq '-d|autowp|--cd|~|--|bash|.awp-install.abc123/install.sh|--wsl|--yes|--git-name|A Person'
        }
        { Invoke-Wsl -Interactive -Arguments @('-d', 'autowp', '--', 'echo', 'a"b') } | Should -Throw
    }
    It 'quotes an argument with a space for the command line' {
        ConvertTo-WinArg 'A Person' | Should -Be '"A Person"'
        ConvertTo-WinArg 'plain' | Should -Be 'plain'
        ConvertTo-WinArg 'C:\a b\' | Should -Be '"C:\a b\\"'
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
