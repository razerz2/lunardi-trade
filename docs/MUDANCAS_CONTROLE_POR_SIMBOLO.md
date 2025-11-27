# Mudanças Necessárias no EA MQL5 para Controle por Símbolo

## Resumo

O sistema foi atualizado para suportar controle independente por ativo (símbolo). Cada instância do EA deve agora:

1. Identificar seu próprio símbolo usando `Symbol()`
2. Ler o status de controle específico do seu símbolo
3. Atualizar o status do robô específico do seu símbolo

## Mudanças Necessárias

### 1. Atualizar `ControlFlags.mqh`

**Arquivo:** `MQL5/Include/lunardi_trade/ControlFlags.mqh`

#### Mudança na classe `CControlFlags`

Adicionar propriedade para armazenar o símbolo:

```cpp
private:
   CSQLiteWrapper m_sqlite;
   string m_dbPath;
   string m_symbol;  // NOVO: símbolo do EA
   string m_lastStatus;
   datetime m_lastCheck;
```

#### Mudança no construtor

```cpp
CControlFlags::CControlFlags()
{
   m_dbPath = "";
   m_symbol = "";  // NOVO
   m_lastStatus = "stop";
   m_lastCheck = 0;
}
```

#### Mudança no método `Initialize`

```cpp
bool CControlFlags::Initialize(string dbPath)
{
   m_dbPath = dbPath;
   m_symbol = Symbol();  // NOVO: obter símbolo atual
   
   // ... resto do código ...
}
```

#### Mudança no método `ReadStatusFromDB`

**ANTES:**
```cpp
string sql = "SELECT trading_status FROM control_flags WHERE id = 1";
```

**DEPOIS:**
```cpp
string sql = "SELECT trading_status FROM symbol_control_flags WHERE symbol = ?";
int stmt = 0;

if(!m_sqlite.Prepare(sql, stmt))
{
   Print("ERRO ao preparar SELECT de status: ", m_sqlite.GetLastError());
   return "stop";
}

m_sqlite.BindText(stmt, 1, m_symbol);

if(m_sqlite.Step(stmt))
{
   string status = m_sqlite.GetColumnText(stmt, 0);
   m_sqlite.Finalize(stmt);
   
   if(status == "start" || status == "stop" || status == "restart")
      return status;
}
else
{
   m_sqlite.Finalize(stmt);
   // Se não encontrou, criar registro com status 'start'
   EnsureInitialFlag();
   return "start";
}
```

#### Mudança no método `WriteStatusToDB`

**ANTES:**
```cpp
string sql = "UPDATE control_flags SET trading_status = ?, updated_at = ? WHERE id = 1";
```

**DEPOIS:**
```cpp
string sql = "UPDATE symbol_control_flags SET trading_status = ?, updated_at = ? WHERE symbol = ?";
int stmt = 0;

if(!m_sqlite.Prepare(sql, stmt))
{
   Print("ERRO ao preparar UPDATE de status: ", m_sqlite.GetLastError());
   return false;
}

m_sqlite.BindText(stmt, 1, status);
m_sqlite.BindText(stmt, 2, now);
m_sqlite.BindText(stmt, 3, m_symbol);  // NOVO

bool success = m_sqlite.Step(stmt);
m_sqlite.Finalize(stmt);

if(!success)
{
   // Tentar INSERT se não existir
   string errorMsg = "";
   string insertSQL = "INSERT INTO symbol_control_flags (symbol, trading_status, updated_at) VALUES ('" + 
                     m_sqlite.EscapeString(m_symbol) + "', '" + 
                     m_sqlite.EscapeString(status) + "', '" + now + "')";
   
   if(m_sqlite.ExecuteSQL(insertSQL, errorMsg))
   {
      m_lastStatus = status;
      return true;
   }
   
   Print("ERRO ao inserir status: ", errorMsg);
   return false;
}
```

#### Mudança no método `EnsureInitialFlag`

**ANTES:**
```cpp
string sql = "SELECT trading_status FROM control_flags WHERE id = 1";
```

**DEPOIS:**
```cpp
string sql = "SELECT trading_status FROM symbol_control_flags WHERE symbol = ?";
int stmt = 0;

if(!m_sqlite.Prepare(sql, stmt))
{
   // Criar registro inicial
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   string insertSQL = "INSERT INTO symbol_control_flags (symbol, trading_status, updated_at) VALUES ('" + 
                     m_sqlite.EscapeString(m_symbol) + "', 'start', '" + now + "')";
   
   if(!m_sqlite.ExecuteSQL(insertSQL, errorMsg))
   {
      Print("ERRO ao criar registro inicial de controle: ", errorMsg);
      return false;
   }
   
   m_lastStatus = "start";
   return true;
}

m_sqlite.BindText(stmt, 1, m_symbol);

if(m_sqlite.Step(stmt))
{
   m_lastStatus = m_sqlite.GetColumnText(stmt, 0);
   m_sqlite.Finalize(stmt);
   
   if(StringLen(m_lastStatus) == 0)
      m_lastStatus = "start";
   
   return true;
}

// Se não encontrou registro, criar
m_sqlite.Finalize(stmt);

string errorMsg = "";
string now = FormatDateTime(TimeCurrent());
string insertSQL = "INSERT INTO symbol_control_flags (symbol, trading_status, updated_at) VALUES ('" + 
                  m_sqlite.EscapeString(m_symbol) + "', 'start', '" + now + "')";

if(!m_sqlite.ExecuteSQL(insertSQL, errorMsg))
{
   Print("ERRO ao criar registro inicial de controle: ", errorMsg);
   return false;
}

m_lastStatus = "start";
return true;
```

### 2. Atualizar `DatabaseLogger.mqh`

**Arquivo:** `MQL5/Include/lunardi_trade/DatabaseLogger.mqh`

#### Mudança na classe `CDatabaseLogger`

Adicionar propriedade para armazenar o símbolo:

```cpp
private:
   CSQLiteWrapper m_sqlite;
   string m_dbPath;
   string m_symbol;  // NOVO: símbolo do EA
```

#### Mudança no construtor

```cpp
CDatabaseLogger::CDatabaseLogger()
{
   m_dbPath = "";
   m_symbol = "";  // NOVO
}
```

#### Mudança no método `Initialize`

```cpp
bool CDatabaseLogger::Initialize(string dbPath)
{
   m_dbPath = dbPath;
   m_symbol = Symbol();  // NOVO: obter símbolo atual
   
   // ... resto do código ...
}
```

#### Mudança no método `CreateTablesIfNotExists`

Adicionar criação das novas tabelas:

```cpp
// Criar tabela symbol_control_flags
string sqlSymbolControl = "CREATE TABLE IF NOT EXISTS symbol_control_flags ("
                         "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                         "symbol TEXT NOT NULL UNIQUE, "
                         "trading_status TEXT NOT NULL DEFAULT 'start', "
                         "created_at TEXT, "
                         "updated_at TEXT)";

if(!m_sqlite.ExecuteSQL(sqlSymbolControl, errorMsg))
{
   Print("ERRO ao criar tabela symbol_control_flags: ", errorMsg);
}

// Criar tabela symbol_robot_status
string sqlSymbolRobotStatus = "CREATE TABLE IF NOT EXISTS symbol_robot_status ("
                             "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                             "symbol TEXT NOT NULL UNIQUE, "
                             "current_stage TEXT, "
                             "message TEXT, "
                             "last_poi TEXT, "
                             "last_volume_signal TEXT, "
                             "last_choch TEXT, "
                             "last_ob TEXT, "
                             "last_error TEXT, "
                             "created_at TEXT, "
                             "updated_at TEXT)";

if(!m_sqlite.ExecuteSQL(sqlSymbolRobotStatus, errorMsg))
{
   Print("ERRO ao criar tabela symbol_robot_status: ", errorMsg);
}
```

#### Mudança no método `UpdateRobotStatus`

**ANTES:**
```cpp
string sql = "UPDATE robot_status SET ... WHERE id = 1";
```

**DEPOIS:**
```cpp
string sql = "UPDATE symbol_robot_status SET "
            "current_stage = ?, "
            "message = ?, "
            "last_poi = ?, "
            "last_volume_signal = ?, "
            "last_choch = ?, "
            "last_ob = ?, "
            "last_error = ?, "
            "updated_at = ? "
            "WHERE symbol = ?";  // MUDANÇA: WHERE symbol = ?

int stmt = 0;
if(!m_sqlite.Prepare(sql, stmt))
{
   Print("ERRO ao preparar UPDATE de robot_status: ", m_sqlite.GetLastError());
   return;
}

// Bind parâmetros (mesmo que antes)
m_sqlite.BindText(stmt, 1, stage);
m_sqlite.BindText(stmt, 2, message);
// ... bind dos outros campos ...
m_sqlite.BindText(stmt, 8, now);
m_sqlite.BindText(stmt, 9, m_symbol);  // NOVO: bind do símbolo

if(!m_sqlite.Step(stmt))
{
   // Se UPDATE não afetou nenhuma linha, tentar INSERT
   m_sqlite.Finalize(stmt);
   
   string insertSQL = "INSERT INTO symbol_robot_status (symbol, current_stage, message, last_poi, "
                     "last_volume_signal, last_choch, last_ob, last_error, created_at, updated_at) "
                     "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
   
   int insertStmt = 0;
   if(!m_sqlite.Prepare(insertSQL, insertStmt))
   {
      Print("ERRO ao preparar INSERT de symbol_robot_status: ", m_sqlite.GetLastError());
      return;
   }
   
   m_sqlite.BindText(insertStmt, 1, m_symbol);
   m_sqlite.BindText(insertStmt, 2, stage);
   m_sqlite.BindText(insertStmt, 3, message);
   // ... bind dos outros campos ...
   m_sqlite.BindText(insertStmt, 9, now);
   m_sqlite.BindText(insertStmt, 10, now);
   
   if(!m_sqlite.Step(insertStmt))
   {
      Print("ERRO ao inserir symbol_robot_status: ", m_sqlite.GetLastError());
   }
   
   m_sqlite.Finalize(insertStmt);
}
else
{
   m_sqlite.Finalize(stmt);
}
```

## Resumo das Mudanças

### Tabelas Antigas (ainda existem, mas não são mais usadas)
- `control_flags` - substituída por `symbol_control_flags`
- `robot_status` - substituída por `symbol_robot_status`

### Tabelas Novas
- `symbol_control_flags` - controle por símbolo
- `symbol_robot_status` - status do robô por símbolo

### Queries que Mudaram

1. **Leitura de status:**
   - ANTES: `SELECT trading_status FROM control_flags WHERE id = 1`
   - DEPOIS: `SELECT trading_status FROM symbol_control_flags WHERE symbol = ?`

2. **Update de status:**
   - ANTES: `UPDATE control_flags SET ... WHERE id = 1`
   - DEPOIS: `UPDATE symbol_control_flags SET ... WHERE symbol = ?`

3. **Update de robot_status:**
   - ANTES: `UPDATE robot_status SET ... WHERE id = 1`
   - DEPOIS: `UPDATE symbol_robot_status SET ... WHERE symbol = ?`

## Compatibilidade

- O EA já roda em múltiplas instâncias (uma por gráfico)
- Cada instância agora controla apenas seu próprio símbolo
- Não há conflito entre instâncias diferentes
- O painel Laravel mostra todos os símbolos e permite controle individual

## Testes Recomendados

1. Executar o EA em múltiplos gráficos com símbolos diferentes
2. Verificar que cada EA lê apenas seu próprio status
3. Verificar que cada EA atualiza apenas seu próprio status
4. Testar START/STOP/RESTART de cada símbolo pelo painel
5. Verificar que as mudanças não afetam outras instâncias

