# Lunardi Trade - Sistema de Trading SMC + Volume

Sistema completo de trading automatizado baseado em Smart Money Concepts (SMC) e Análise de Volume, composto por:

1. **Expert Advisor (EA) para MetaTrader 5** - Robô de trading em MQL5
2. **Painel Web em Laravel** - Interface para monitoramento e controle

## Estrutura do Projeto

```
lunardi-trade/
├── MQL5/
│   ├── Experts/
│   │   └── lunardi-trade/
│   │       └── lunardi-trade.mq5 (EA principal)
│   └── Include/
│       └── lunardi_trade/
│           ├── MarketStructure.mqh (Análise SMC)
│           ├── VolumeAnalysis.mqh (Análise de Volume)
│           ├── TradeManager.mqh (Gerenciamento de ordens)
│           ├── SQLiteWrapper.mqh (Wrapper SQLite DLL)
│           ├── DatabaseLogger.mqh (Registro em banco SQLite)
│           └── ControlFlags.mqh (Controle Start/Stop SQLite)
└── lunardi-trade-panel/ (Projeto Laravel)
```

## Estratégia de Trading

A estratégia baseia-se na confluência do **Smart Money Concept (SMC)** com **Análise de Volume**, buscando entradas de alta probabilidade em reversões de tendência.

### Requisitos da Estratégia

1. **Análise de estrutura no HTF (Higher Time Frame)**
   - Identificação de BOS (Break of Structure)
   - Supply/Demand Zones não mitigadas
   - Liquidity Sweep (opcional)

2. **Confirmação no LTF (Lower Time Frame)**
   - CHoCH (Change of Character)
   - Identificação de novo Order Block / mini zona

3. **Confirmação de Volume**
   - Divergência de volume OU
   - HVN (High Volume Node) dentro da zona

4. **Entrada**
   - Reteste do Order Block após o CHoCH
   - Stop Loss acima/abaixo do topo/fundo que causou o CHoCH
   - Take Profit com RR 2:1 (configurável)

## Instalação

### Parte 1: Expert Advisor (MQL5)

#### 1.1. Instalar SQLite3 DLL

**IMPORTANTE:** O EA requer a DLL SQLite3 para funcionar corretamente. Sem ela, o EA não conseguirá acessar o banco de dados.

1. Baixe a DLL SQLite3 para Windows (versão 64-bit):
   - Site oficial: https://www.sqlite.org/download.html
   - Ou use uma versão compilada: https://github.com/willykornieko/MQL5-SQLite3
   - **Recomendado:** Use a DLL do repositório MQL5-SQLite3 que já está adaptada para MQL5

2. Copie `sqlite3.dll` para a pasta `Libraries` do MetaTrader 5:
   - Caminho: `C:\Users\[Usuário]\AppData\Roaming\MetaQuotes\Terminal\[ID]\MQL5\Libraries\`
   - Ou via MetaEditor: File → Open Data Folder → MQL5 → Libraries

3. **Permitir DLLs no MetaTrader 5:**
   - Abra o MetaTrader 5
   - Vá em Tools → Options → Expert Advisors
   - Marque a opção **"Allow DLL imports"**
   - Clique em OK

#### 1.2. Instalar o Expert Advisor

1. Copie a pasta `MQL5` para o diretório de dados do MetaTrader 5:
   - Windows: `C:\Users\[Usuário]\AppData\Roaming\MetaQuotes\Terminal\[ID]\MQL5\`
   - Ou via MetaEditor: File → Open Data Folder

2. Compile o EA no MetaEditor:
   - Abra `lunardi-trade.mq5`
   - Pressione F7 ou clique em Compile
   - Verifique se não há erros
   - **Se houver erro sobre DLL não encontrada**, verifique se a `sqlite3.dll` está na pasta `Libraries`

#### 1.3. Configurar o Banco de Dados

1. Crie o diretório para o banco SQLite:
   ```
   C:\lunardi-trade\
   ```

2. Configure o caminho do banco SQLite no input do EA:
   ```
   SqliteDbPath = "C:\\lunardi-trade\\lunardi_trade.sqlite"
   ```
   
   **IMPORTANTE:** Use barras duplas (`\\`) no caminho do Windows.

3. O EA criará automaticamente o banco e as tabelas na primeira execução.

#### 1.4. Ajustar Parâmetros

Ajuste os parâmetros do EA conforme necessário:
   - Timeframes (HTF/LTF)
   - Risk per Trade
   - Stop Loss Min/Max
   - Etc.

### Parte 2: Painel Laravel

1. Instale as dependências:
```bash
cd lunardi-trade-panel
composer install
```

2. Configure o arquivo `.env`:
```env
DB_CONNECTION=sqlite
DB_DATABASE=C:/lunardi-trade/lunardi_trade.sqlite
```

3. Execute as migrations:
```bash
php artisan migrate
```

4. **Criar usuário admin:**
```bash
php artisan db:seed
```

Isso criará automaticamente um usuário admin com:
- **Email:** `admin@admin.com`
- **Senha:** `123456`

> **Nota:** O seeder usa `updateOrCreate`, então você pode executá-lo quantas vezes quiser sem criar usuários duplicados.

6. Inicie o servidor:
```bash
php artisan serve
```

### Credenciais Padrão

Após executar o seeder, você pode fazer login com:

- **Email:** `admin@admin.com`
- **Senha:** `123456`

**⚠️ IMPORTANTE:** Altere a senha padrão após o primeiro login em produção!

### Alterar Senha do Admin

Para alterar a senha do usuário admin:

**Opção 1 - Via Tinker:**
```bash
php artisan tinker
```

No tinker, execute:
```php
$user = \App\Models\User::where('email', 'admin@admin.com')->first();
$user->password = bcrypt('nova_senha_aqui');
$user->save();
```

**Opção 2 - Via Painel:**
- Faça login como admin
- Acesse o perfil (menu superior direito)
- Altere a senha na seção de configurações

## Banco de Dados SQLite

O banco SQLite é compartilhado entre o EA e o Laravel:

- **EA (MQL5)**: 
  - Escreve trades e logs
  - Lê `symbol_control_flags` para verificar status de controle por símbolo
  - Escreve `symbol_robot_status` com telemetria em tempo real por símbolo
  - Escreve `symbol_status_history` com histórico de etapas
- **Laravel**: 
  - Lê trades, logs, `symbol_robot_status` e `symbol_status_history`
  - Escreve `symbol_control_flags` para controlar cada ativo
  - Escreve `trading_symbols` ao sincronizar símbolos
  - Escreve `system_flags` para flags de sistema

### Tabelas

- **trades**: Registro de todas as operações
- **control_flags**: Status global do robô (start/stop/restart) - legado
- **robot_status**: Telemetria em tempo real do robô (etapas, POIs, CHoCH, Order Blocks) - legado
- **symbol_control_flags**: Controle por símbolo (start/stop/restart por ativo)
- **symbol_robot_status**: Status detalhado por símbolo (etapas, POIs, CHoCH, Order Blocks por ativo)
- **symbol_status_history**: Histórico de etapas por símbolo
- **trading_symbols**: Símbolos sincronizados do MetaTrader
- **system_flags**: Flags de sistema (ex: request_symbols_resync)
- **log_entries**: Mensagens de log do EA

## Uso

### No MetaTrader 5

1. Arraste o EA para um gráfico
2. Configure os parâmetros
3. O EA iniciará operando automaticamente se `trading_status = "start"`

### No Painel Laravel

1. Acesse `http://localhost:8000`
2. Faça login
3. **Dashboard**: Visualize estatísticas e gráficos
4. **Trades**: Liste e filtre operações
5. **Controle do Robô**: Controle global e por ativo (Start/Stop/Restart)
6. **Ativos**: Lista de todos os símbolos monitorados com status individual
7. **Status do Robô**: Monitoramento em tempo real do robô (etapas, POIs, CHoCH, etc.)
8. **Configuração**: Configurações do sistema e sincronização de símbolos
9. **Logs**: Visualize logs do sistema

## Notas Importantes

### Implementação SQLite

O EA usa **SQLite real** através de DLL, sem fallbacks. Todas as operações de banco de dados são executadas diretamente no SQLite:

- ✅ Trades são registrados diretamente na tabela `trades`
- ✅ Logs são registrados diretamente na tabela `log_entries`
- ✅ Controle Start/Stop/Restart é lido/escrito diretamente na tabela `control_flags`
- ❌ **Não há fallback CSV, JSON ou TXT**

### Solução de Problemas

**EA não compila:**
- Verifique se a `sqlite3.dll` está na pasta `Libraries`
- Verifique se "Allow DLL imports" está habilitado nas opções do MT5

**Erro ao abrir banco:**
- Verifique se o diretório `C:\lunardi-trade\` existe
- Verifique permissões de escrita no diretório
- Verifique se o caminho está correto (use `\\` no Windows)

**Erro ao executar SQL:**
- Verifique os logs do EA no terminal do MT5
- Verifique se o banco SQLite não está corrompido
- Tente deletar o banco e deixar o EA recriar

### Segurança

- O EA precisa ter permissões de escrita no diretório do banco
- Configure permissões adequadas no Windows
- Considere usar autenticação no painel Laravel em produção

## Desenvolvimento

### Estrutura MQL5

- **MarketStructure.mqh**: Implementa análise de estrutura SMC (BOS, POIs, CHoCH)
- **VolumeAnalysis.mqh**: Implementa análise de volume (divergência, HVN)
- **TradeManager.mqh**: Gerencia ordens e cálculo de lote
- **SQLiteWrapper.mqh**: Wrapper para acesso à DLL SQLite3
- **DatabaseLogger.mqh**: Registra trades e logs diretamente no SQLite
- **ControlFlags.mqh**: Controla estado do robô via SQLite (lê/escreve control_flags)

### Estrutura Laravel

- **Controllers**: 
  - DashboardController, TradeController, LogController
  - RobotController, RobotStatusController, RobotConfigController
  - SymbolRobotController, SymbolControlController
  - ProfileController (autenticação)
- **Models**: 
  - Trade, LogEntry, ControlFlag, RobotStatus
  - SymbolControlFlag, SymbolRobotStatus, SymbolStatusHistory
  - TradingSymbol, SystemFlag, User
- **Views**: Blade templates para dashboard, trades, logs, controle do robô, status, ativos e configuração

## Sistema de Monitoramento de Status

O sistema possui telemetria completa para monitorar o robô em tempo real. Acesse **Status do Robô** no painel para ver:

- ✅ Etapa atual do robô (scanning_htf, in_poi, checking_volume, etc.)
- ✅ Mensagem descritiva do que está acontecendo
- ✅ Último POI detectado (Supply/Demand Zone)
- ✅ Último sinal de volume (divergence/hvn/both)
- ✅ Último CHoCH detectado
- ✅ Último Order Block identificado
- ✅ Erros, se houver
- ✅ Timestamp da última atualização

Para mais detalhes, consulte `docs/ROBOT_STATUS.md`.

## Limpeza e Otimização do Código

O projeto foi revisado e otimizado:

- ✅ Removidos controllers não utilizados (`ControlFlagController`, `LogEntryController`)
- ✅ Removida view não utilizada (`robot/index.blade.php`)
- ✅ Removidos imports não utilizados em todos os controllers
- ✅ Código limpo e organizado
- ✅ Sem código morto ou não utilizado

## Licença

Projeto desenvolvido para fins educacionais.

