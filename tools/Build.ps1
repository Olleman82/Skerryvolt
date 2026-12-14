[CmdletBinding()]
param(
    [string]$Godot = '',
    [string]$Python = 'python',
    [switch]$TestOnly
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
Push-Location -LiteralPath $root
try {
    if(!$Godot){$Godot=Join-Path $root '..\work\godot\Godot_v4.8-stable_win64_console.exe'}
    $Godot=(Resolve-Path -LiteralPath $Godot).Path
    New-Item -ItemType Directory -Force -Path 'work','work/qa','windows','web','preview' | Out-Null
    function Invoke-Skerryvolt([string] $Name,[string[]] $Options) {
        $log=Join-Path $root "work/$Name.log"
        & $Godot --headless --path game --log-file "$root/work/engine-$Name.log" @Options *> $log
        if($LASTEXITCODE -ne 0 -or (Select-String -Quiet -LiteralPath $log -Pattern 'ERROR:|Parse Error|Failed to load|^FAIL |^.* FAIL ')){
            Get-Content -LiteralPath $log -Tail 30
            throw "Godot failed at $Name"
        }
        Write-Output "$Name OK"
    }
    Invoke-Skerryvolt 'import' @('--editor','--import')
    Invoke-Skerryvolt 'startup' @('--quit-after','12','--','--qa=smoke')
    function Test-SkerryvoltCampaign {
        foreach($task in @('coast_test','world_tests','routes','world_smoke')){
            $parameters=@('--script',"$root/tools/$task.gd")
            if($task -eq 'world_smoke'){$parameters+=@('--','--qa=smoke')}
            Invoke-Skerryvolt $task $parameters
            Get-Content -LiteralPath "work/$task.log" -Tail 2
        }
        Invoke-Skerryvolt 'collection' @('--script',"$root/tools/collection.gd",'--','--qa=smoke')
        Invoke-Skerryvolt 'resume' @('--script',"$root/tools/collection.gd",'--','--qa=smoke','--resume')
        if(!(Select-String -Quiet -LiteralPath work/world_tests.log -Pattern 'World +\d+ passed, 0 failed') -or
           !(Select-String -Quiet -LiteralPath work/collection.log -Pattern '^COLLECTION 16/16') -or
           !(Select-String -Quiet -LiteralPath work/resume.log -Pattern '^RESUMED in second process, 16/16') -or
           !(Select-String -Quiet -LiteralPath work/routes.log -Pattern '^Routes failed 0') -or
           @(Select-String -LiteralPath work/routes.log -Pattern '^S[234] +\w+ +OK').Count -ne 17 -or
           @(Select-String -LiteralPath work/coast_test.log -Pattern '^S1 \w+ OK').Count -ne 3 -or
           @(Select-String -LiteralPath work/world_smoke.log -Pattern '^RESULT won').Count -ne 4){
            throw 'Test summary incomplete'
        }
    }
    Test-SkerryvoltCampaign
    if(!$TestOnly){
        Invoke-Skerryvolt 'licenses' @('--script',"$root/tools/licenses.gd")
        Invoke-Skerryvolt 'windows' @('--editor','--export-release','Windows Desktop',"$root/windows/Skerryvolt.exe")
        Invoke-Skerryvolt 'web' @('--editor','--export-release','Web',"$root/web/index.html")
        & $Python tools/web.py
        if($LASTEXITCODE){throw 'Web validation failed'}
        Get-Item -LiteralPath windows/Skerryvolt.exe,web/index.pck | Select-Object Name,Length
    }
} finally {
    Pop-Location
}
