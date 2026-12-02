# Compila o Papyrus do IAFT. Usa o compilador original do Creation Kit quando instalado.
param(
    [string]$GamePath = 'C:\Program Files (x86)\Steam\steamapps\common\Skyrim Special Edition',
    [string]$ExtraSourcePath = '',
    [string]$PapyrusExtenderModPath = "C:\Modding\MO2\mods\powerofthree's Papyrus Extender"
)

$ErrorActionPreference = 'Stop'
$base = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = (Resolve-Path -LiteralPath (Join-Path $base '..\..')).Path
$package = Join-Path $repo 'Nexus\Invisibility affects followers too\SkyPatcher'
$source = Join-Path $base 'Source\IAFT_InvisibilitySync.psc'
$output = Join-Path $package 'Scripts'
$pex = Join-Path $output 'IAFT_InvisibilitySync.pex'

if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw "Fonte nao encontrada: $source. Mantenha a fonte na pasta scripts\Papyrus\Source do repositorio."
}

# Procura tanto a instalacao comum quanto a subpasta Original Compiler do seu Skyrim.
$compilerCandidates = @(
    (Join-Path $GamePath 'Papyrus Compiler\Original Compiler\PapyrusCompiler.exe'),
    (Join-Path $GamePath 'Papyrus Compiler\PapyrusCompiler.exe'),
    (Join-Path $GamePath 'Data\Papyrus Compiler\PapyrusCompiler.exe')
)
$compiler = $compilerCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $compiler) {
    throw "PapyrusCompiler.exe nao encontrado em $GamePath. Confira a instalacao do Creation Kit."
}

# O arquivo de flags tambem fica na subpasta Original Compiler desta instalacao.
$flagCandidates = @(
    (Join-Path $GamePath 'Papyrus Compiler\Original Compiler\TESV_Papyrus_Flags.flg'),
    (Join-Path $GamePath 'Papyrus Compiler\TESV_Papyrus_Flags.flg'),
    (Join-Path $GamePath 'Data\Scripts\Source\TESV_Papyrus_Flags.flg'),
    (Join-Path $GamePath 'Data\Source\Scripts\TESV_Papyrus_Flags.flg')
)
$flags = $flagCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $flags) {
    throw 'TESV_Papyrus_Flags.flg nao encontrado. Verifique a pasta Original Compiler.'
}

# Fontes .psc necessarias para resolver os tipos e as funcoes do Papyrus.
$includeCandidates = @(
    (Join-Path $base 'Source'),
    'C:\Modding\MO2\mods\Scripts\Source\Scripts',
    (Join-Path $GamePath 'Data\Scripts\Source'),
    (Join-Path $GamePath 'Data\Source\Scripts'),
    (Join-Path $GamePath 'Data\Scripts\Source\Scripts'),
    (Join-Path $GamePath 'Data\Source\Scripts\Source'),
    (Join-Path $GamePath 'Data\Scripts\Source\SKSE'),
    (Join-Path $GamePath 'Data\Source\Scripts\SKSE')
)
if ($ExtraSourcePath) { $includeCandidates = @($ExtraSourcePath -split ';') + $includeCandidates }

# Fontes SKSE, quando instaladas como mod separado no MO2.
$modsRoot = Split-Path -Parent $PapyrusExtenderModPath
if (Test-Path -LiteralPath $modsRoot -PathType Container) {
    $skseMods = Get-ChildItem -LiteralPath $modsRoot -Directory | Where-Object { $_.Name -match '^(SKSE64|SKSE( |$)|Skyrim Script Extender)' }
    foreach ($mod in $skseMods) {
        foreach ($relative in @('Scripts\Source', 'Source\Scripts', 'Data\Scripts\Source', 'Data\Source\Scripts')) {
            $folder = Join-Path $mod.FullName $relative
            if (Test-Path -LiteralPath (Join-Path $folder 'SKSE.psc') -PathType Leaf) {
                $includeCandidates = @($folder) + $includeCandidates
            }
        }
    }
}

# Localiza as fontes do Papyrus Extender diretamente na instalacao do MO2.
# O .psc pode estar em Scripts\Source, Source\Scripts ou outra subpasta.
if ($PapyrusExtenderModPath -and (Test-Path -LiteralPath $PapyrusExtenderModPath -PathType Container)) {
    $po3Encontrado = Get-ChildItem -LiteralPath $PapyrusExtenderModPath -Filter 'PO3_SKSEFunctions.psc' -File -Recurse -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($po3Encontrado) {
        $includeCandidates += $po3Encontrado.DirectoryName
    } else {
        Write-Warning "PO3_SKSEFunctions.psc nao foi encontrado dentro de '$PapyrusExtenderModPath'. O mod pode conter apenas o .pex; sera necessario obter o codigo-fonte .psc."
    }
}
$includeFolders = @($includeCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -Unique)
$po3 = $includeFolders | ForEach-Object { Join-Path $_ 'PO3_SKSEFunctions.psc' } |
    Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $po3) {
    throw "PO3_SKSEFunctions.psc nao encontrado. Consulte o diretório do mod em $PapyrusExtenderModPath. Se nao houver .psc, instale as fontes Papyrus do Papyrus Extender e indique -ExtraSourcePath para a pasta que contem o arquivo."
}

# Confere as dependencias basicas antes de chamar o compilador.
$required = @('ActiveMagicEffect.psc', 'Actor.psc', 'Spell.psc', 'Game.psc', 'Form.psc', 'ObjectReference.psc', 'Utility.psc')
function Get-MissingSources {
    param([string[]]$Folders)
    foreach ($name in $required) {
        $found = $false
        foreach ($folder in $Folders) {
            if (Test-Path -LiteralPath (Join-Path $folder $name) -PathType Leaf) { $found = $true; break }
        }
        if (-not $found) { $name }
    }
}

# Usa uma pasta temporaria: nao modifica o Data do Skyrim nem os mods do MO2.
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ('IAFT_compile_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    $missing = @(Get-MissingSources -Folders $includeFolders)
    if ($missing.Count -gt 0) {
        $archive = Join-Path $GamePath 'Data\Scripts.zip'
        if (Test-Path -LiteralPath $archive -PathType Leaf) {
            $extracted = Join-Path $temp 'CK_sources'
            Write-Host "Extraindo fontes do Creation Kit: $archive"
            Expand-Archive -LiteralPath $archive -DestinationPath $extracted
            $ckFolders = @(Get-ChildItem -LiteralPath $extracted -Filter 'ActiveMagicEffect.psc' -File -Recurse | ForEach-Object { $_.DirectoryName } | Select-Object -Unique)
            $includeFolders = @($includeFolders + $ckFolders | Select-Object -Unique)
        }
    }
    $missing = @(Get-MissingSources -Folders $includeFolders)
    if ($missing.Count -gt 0) {
        throw "Fontes basicas ausentes: $($missing -join ', '). Verifique Data\Scripts.zip do Creation Kit ou informe -ExtraSourcePath com a pasta que contem os arquivos .psc (nao .pex)."
    }

    # Compila em uma pasta limpa, para nao confundir um PEX antigo com o novo.
    $staging = Join-Path $temp 'compiled'
    New-Item -ItemType Directory -Path $staging | Out-Null
    $newPex = Join-Path $staging 'IAFT_InvisibilitySync.pex'
    Write-Host "Compilador: $compiler"
    Write-Host "Flags: $flags"
    Write-Host "PO3: $po3"
    Write-Host 'Diretorios de importacao:'
    $includeFolders | ForEach-Object { Write-Host "  $_" }
    Write-Host "Saida: $pex"
    Push-Location (Split-Path -Parent $compiler)
    try {
        & $compiler $source "-f=$flags" "-i=$($includeFolders -join ';')" "-o=$staging"
        $exitCode = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($exitCode -ne 0 -or -not (Test-Path -LiteralPath $newPex -PathType Leaf)) {
        throw "Compilacao falhou (codigo $exitCode). Nenhum PEX existente foi substituido. Confira as mensagens acima."
    }
    New-Item -ItemType Directory -Path $output -Force | Out-Null
    Copy-Item -LiteralPath $newPex -Destination $pex -Force
    Write-Host 'OK: Scripts\IAFT_InvisibilitySync.pex gerado.' -ForegroundColor Green
} finally {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
