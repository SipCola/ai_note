param([Parameter(Mandatory)][string]$Godot, [switch]$ReuseRuntime)
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    python tools/export_config.py
    if ($LASTEXITCODE) { throw 'Config validation failed' }
    New-Item -ItemType Directory -Force web | Out-Null
    Set-Content web/.gdignore ''
    & $Godot --headless --import | Out-Host
    if ($LASTEXITCODE) { throw 'Import failed' }
    if ($ReuseRuntime) {
        if (!(Test-Path web/index.js) -or !(Test-Path web/index.html) -or (!(Test-Path web/index.wasm) -and !(Test-Path web/index.wasm.gz))) {
            throw 'Existing Web runtime is missing; run a full export first'
        }
        & $Godot --headless --export-pack Web web/index.pck | Out-Host
    } else {
        & $Godot --headless --export-release Web web/index.html | Out-Host
    }
    if ($LASTEXITCODE) { throw 'Export failed' }
    Copy-Item tools/toy.css,tools/toy_store.js,tools/toy.js,tools/forge_art.js,tools/opening.js,tools/opening.css -Destination web
    if (!$ReuseRuntime) {
    $html = [IO.File]::ReadAllText("$PSScriptRoot/web/index.html")
    $scripts = @'
<link rel="stylesheet" href="./toy.css">
<link rel="stylesheet" href="./opening.css">
<script src="./forge_art.js"></script>
<script>
if (!window.toy && !['localhost', '127.0.0.1', '[::1]'].includes(location.hostname)) {
    const sdk = document.createElement('script')
    sdk.id = 'toy-sdk'
    sdk.src = 'https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js'
    document.head.append(sdk)
}
</script>
<script src="./toy_store.js"></script>
<script src="./toy.js"></script>
</head>
'@
    if (!$html.Contains('</head>')) { throw 'Missing HTML head' }
    if (!$html.Contains('id="status-splash"') -or !$html.Contains('statusProgress.value = current;')) { throw 'Unexpected Web loader' }
    $html = $html -replace '<img id="status-splash"[^>]*>', ''
    $html = $html.Replace('</canvas>', '</canvas><script src="./opening.js"></script>')
    $html = $html.Replace('statusProgress.value = current;', 'window.SwordSplash?.progress(current,total); statusProgress.value = current;')
    $html = $html.Replace("setStatusMode('hidden');", "window.SwordSplash?.progress(1,1); setStatusMode('hidden');")
    $html = $html.Replace("setStatusMode('notice');", "window.SwordSplash?.finish(); setStatusMode('notice');")
    [IO.File]::WriteAllText("$PSScriptRoot/web/index.html",$html.Replace('</head>', $scripts))
    }
    python tools/pack_web.py
    if ($LASTEXITCODE) { throw 'Web compression failed' }
} finally { Pop-Location }
