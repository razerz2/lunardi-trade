<#
=============================================================================
 LUNARDI TRADE - INSTALAÇÃO COMPLETA AUTOMÁTICA (VERSÃO PRO)
 Autor: Rafael Flores (Rafsn)
 Documentação: https://github.com/razerz2/lunardi-trade
=============================================================================
#>

# ============================
# CONFIGURAÇÃO DE LOG
# ============================
$LogFile = "C:\lunardi-trade\install_log.txt"

function Log {
    param([string]$msg, [string]$type = "INFO")

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$timestamp][$type] $msg"

    Write-Host $line

    Add-Content -Path $LogFile -Value $line
}

# Criar pasta de log se necessário
if (!(Test-Path "C:\lunardi-trade\")) {
    New-Item -ItemType Directory -Path "C:\lunardi-trade\" | Out-Null
}

Log "==== INÍCIO DA INSTALAÇÃO ====" "INFO"


# ============================
# FUNÇÕES PRO
# ============================

function Test-Program {
    param([string]$cmd)

    try {
        & $cmd --version *> $null
        return $true
    } catch {
        return $false
    }
}

function Safe-Run {
    param(
        [scriptblock]$Action,
        [string]$Description
    )

    Log "EXECUTANDO: $Description" "INFO"

    try {
        & $Action
        Log "SUCESSO: $Description" "SUCCESS"
    }
    catch {
        Log "ERRO: $Description - $_" "ERROR"
    }
}

function Download-IfNotExists {
    param($url, $path)

    if (!(Test-Path $path)) {
        Log "Baixando arquivo: $url"
        try {
            Invoke-WebRequest -Uri $url -OutFile $path -UseBasicParsing
            Log "Download concluído: $path"
        } catch {
            Log "Erro ao baixar $url -> $_" "ERROR"
        }
    }
}


# ============================
# PASSO 1 - PRÉ-REQUISITOS
# ============================
Log "[1/9] Verificando pré-requisitos..."

if (!(Test-Program "php")) {
    Log "PHP não encontrado!" "ERROR"
    exit
}

if (!(Test-Program "composer")) {
    Log "Composer não encontrado!" "ERROR"
    exit
}

if (!(Test-Program "node")) {
    Log "Node.js não encontrado!" "ERROR"
    exit
}

Log "Pré-requisitos OK."


# ============================
# PASSO 2 - CRIA PASTAS
# ============================
Safe-Run {
    New-Item -ItemType Directory -Force -Path "C:\lunardi-trade" | Out-Null
} "Criar pasta raiz C:\lunardi-trade"


# ============================
# PASSO 3 - BAIXAR REPOSITÓRIO
# ============================
$repo = "https://github.com/razerz2/lunardi-trade.git"
$panelPath = "C:\lunardi-trade\panel"

if (Test-Program "git") {
    Safe-Run { git clone $repo $panelPath } "Clonar repositório do GitHub"
}
else {
    Safe-Run {
        $zip = "C:\lunardi-trade\repo.zip"
        Invoke-WebRequest -Uri "$repo/archive/refs/heads/main.zip" -OutFile $zip
        Expand-Archive -Path $zip -DestinationPath "C:\lunardi-trade" -Force
        Rename-Item "C:\lunardi-trade\lunardi-trade-main" -NewName "panel"
    } "Baixar repositório sem Git"
}


# ============================
# PASSO 4 - LARAVEL
# ============================
Set-Location $panelPath

Safe-Run { composer install } "Instalar dependências Composer"
Safe-Run { npm install } "Instalar dependências Node"
Safe-Run { npm run build } "Compilar assets"


# ============================
# PASSO 5 - CONFIGURAR ENV
# ============================
Safe-Run {
    Copy-Item ".env.example" ".env" -Force

    $envData = Get-Content ".env"
    $envData = $envData -replace "DB_CONNECTION=mysql","DB_CONNECTION=sqlite"
    $envData = $envData -replace "DB_DATABASE=.*","DB_DATABASE=C:\\lunardi-trade\\lunardi_trade.sqlite"
    Set-Content ".env" $envData
} "Gerar e configurar .env"

Safe-Run { php artisan key:generate } "Gerar APP_KEY"


# ============================
# PASSO 6 - BANCO SQLITE
# ============================
Safe-Run {
    $dbFile = "C:\lunardi-trade\lunardi_trade.sqlite"
    if (!(Test-Path $dbFile)) { New-Item $dbFile -ItemType File }
} "Criar banco SQLite"

Safe-Run { php artisan migrate } "Executar migrations"
Safe-Run { php artisan db:seed } "Executar seeders"


# ============================
# PASSO 7 - DLL SQLITE
# ============================
$mt5Dir = "$env:APPDATA\MetaQuotes\Terminal"
$mt5 = Get-ChildItem $mt5Dir -Directory | Select-Object -First 1
$libPath = "$($mt5.FullName)\MQL5\Libraries"

Safe-Run {
    New-Item -ItemType Directory -Force -Path $libPath | Out-Null
} "Criar pasta de Libraries no MT5"

Safe-Run {
    $zipUrl = "https://www.sqlite.org/2024/sqlite-dll-win64-x64-3450200.zip"
    $zipDl = "C:\lunardi-trade\sqlite.zip"
    Download-IfNotExists $zipUrl $zipDl
    Expand-Archive -Path $zipDl -DestinationPath "C:\lunardi-trade\sqlite" -Force
    Copy-Item "C:\lunardi-trade\sqlite\sqlite3.dll" $libPath -Force
} "Baixar e instalar sqlite3.dll"


# ============================
# PASSO 8 - COPIAR EA
# ============================
$eaPath = "$($mt5.FullName)\MQL5\Experts\lunardi-trade"
$includePath = "$($mt5.FullName)\MQL5\Include\lunardi_trade"

Safe-Run { New-Item -ItemType Directory -Force -Path $eaPath | Out-Null } "Criar pasta do EA"
Safe-Run { New-Item -ItemType Directory -Force -Path $includePath | Out-Null } "Criar pasta Include do EA"

Safe-Run { Copy-Item "$panelPath\mql5\ea\*" $eaPath -Force } "Copiar EA"
Safe-Run { Copy-Item "$panelPath\mql5\include\*" $includePath -Force } "Copiar includes"


# ============================
# FINAL
# ============================

Log "==== INSTALAÇÃO CONCLUÍDA COM SUCESSO ====" "SUCCESS"

Write-Host ""
Write-Host "INSTALAÇÃO COMPLETA!" -ForegroundColor Green
Write-Host "Painel: C:\lunardi-trade\panel"
Write-Host "Banco SQLite: C:\lunardi-trade\lunardi_trade.sqlite"
Write-Host "EA: $eaPath"
Write-Host "DLL SQLite: $libPath"
Write-Host ""
Write-Host "→ Para iniciar o painel: php artisan serve" -ForegroundColor Cyan
Write-Host "→ Depois abra o MT5 e compile o EA." -ForegroundColor Cyan
Write-Host ""
Write-Host "==== LOG COMPLETO EM: $LogFile ====" -ForegroundColor Yellow
