# Mudanças no MQL5 para Registrar Histórico de Etapas

## Resumo

O sistema agora registra um histórico de mudanças de `current_stage` para cada símbolo na tabela `symbol_status_history`. Isso permite visualizar a cronologia das etapas do robô em um gráfico.

## Tabela `symbol_status_history`

Estrutura:
```sql
CREATE TABLE symbol_status_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    symbol TEXT NOT NULL,
    stage TEXT NOT NULL,
    message TEXT,
    created_at TEXT NOT NULL
);

CREATE INDEX idx_symbol_created ON symbol_status_history(symbol, created_at);
```

## Mudanças Necessárias no `DatabaseLogger.mqh`

### 1. Adicionar método para inserir histórico

Adicionar na classe `CDatabaseLogger`:

```cpp
//+------------------------------------------------------------------+
//| Inserir registro no histórico de etapas                         |
//+------------------------------------------------------------------+
void CDatabaseLogger::InsertStatusHistory(string stage, string message = "")
{
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   string symbol = Symbol(); // Obter símbolo atual
   
   // Preparar INSERT
   string sql = "INSERT INTO symbol_status_history (symbol, stage, message, created_at) VALUES (?, ?, ?, ?)";
   
   int stmt = 0;
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar INSERT de symbol_status_history: ", m_sqlite.GetLastError());
      return;
   }
   
   // Bind parâmetros
   m_sqlite.BindText(stmt, 1, symbol);
   m_sqlite.BindText(stmt, 2, stage);
   
   if(StringLen(message) == 0)
      m_sqlite.BindNull(stmt, 3);
   else
      m_sqlite.BindText(stmt, 3, message);
   
   m_sqlite.BindText(stmt, 4, now);
   
   // Executar
   if(!m_sqlite.Step(stmt))
   {
      Print("ERRO ao inserir symbol_status_history: ", m_sqlite.GetLastError());
   }
   
   m_sqlite.Finalize(stmt);
}
```

### 2. Atualizar método `UpdateRobotStatus`

Modificar o método `UpdateRobotStatus` para verificar se o stage mudou e inserir histórico:

```cpp
//+------------------------------------------------------------------+
//| Atualizar status do robô                                         |
//+------------------------------------------------------------------+
void CDatabaseLogger::UpdateRobotStatus(string stage, string message = "", string jsonPoi = "", 
                                        string volume = "", string jsonChoch = "", string jsonOb = "", 
                                        string error = "")
{
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   string symbol = Symbol(); // Obter símbolo atual
   
   // 1. Ler o stage anterior do symbol_robot_status
   string previousStage = "";
   string sqlRead = "SELECT current_stage FROM symbol_robot_status WHERE symbol = ?";
   int stmtRead = 0;
   
   if(m_sqlite.Prepare(sqlRead, stmtRead))
   {
      m_sqlite.BindText(stmtRead, 1, symbol);
      
      if(m_sqlite.Step(stmtRead))
      {
         previousStage = m_sqlite.GetColumnText(stmtRead, 0);
      }
      
      m_sqlite.Finalize(stmtRead);
   }
   
   // 2. Se o stage mudou, inserir no histórico
   if(previousStage != stage)
   {
      InsertStatusHistory(stage, message);
   }
   
   // 3. Atualizar symbol_robot_status (código existente, mas com WHERE symbol = ?)
   string sql = "UPDATE symbol_robot_status SET "
                "current_stage = ?, "
                "message = ?, "
                "last_poi = ?, "
                "last_volume_signal = ?, "
                "last_choch = ?, "
                "last_ob = ?, "
                "last_error = ?, "
                "updated_at = ? "
                "WHERE symbol = ?";
   
   int stmt = 0;
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar UPDATE de symbol_robot_status: ", m_sqlite.GetLastError());
      return;
   }
   
   // Bind parâmetros
   m_sqlite.BindText(stmt, 1, stage);
   m_sqlite.BindText(stmt, 2, message);
   
   // JSON fields - se vazio, bind NULL, senão bind texto
   if(StringLen(jsonPoi) == 0)
      m_sqlite.BindNull(stmt, 3);
   else
      m_sqlite.BindText(stmt, 3, jsonPoi);
   
   if(StringLen(volume) == 0)
      m_sqlite.BindNull(stmt, 4);
   else
      m_sqlite.BindText(stmt, 4, volume);
   
   if(StringLen(jsonChoch) == 0)
      m_sqlite.BindNull(stmt, 5);
   else
      m_sqlite.BindText(stmt, 5, jsonChoch);
   
   if(StringLen(jsonOb) == 0)
      m_sqlite.BindNull(stmt, 6);
   else
      m_sqlite.BindText(stmt, 6, jsonOb);
   
   if(StringLen(error) == 0)
      m_sqlite.BindNull(stmt, 7);
   else
      m_sqlite.BindText(stmt, 7, error);
   
   m_sqlite.BindText(stmt, 8, now);
   m_sqlite.BindText(stmt, 9, symbol); // NOVO: bind do símbolo
   
   // Executar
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
      
      m_sqlite.BindText(insertStmt, 1, symbol);
      m_sqlite.BindText(insertStmt, 2, stage);
      m_sqlite.BindText(insertStmt, 3, message);
      
      if(StringLen(jsonPoi) == 0)
         m_sqlite.BindNull(insertStmt, 4);
      else
         m_sqlite.BindText(insertStmt, 4, jsonPoi);
      
      if(StringLen(volume) == 0)
         m_sqlite.BindNull(insertStmt, 5);
      else
         m_sqlite.BindText(insertStmt, 5, volume);
      
      if(StringLen(jsonChoch) == 0)
         m_sqlite.BindNull(insertStmt, 6);
      else
         m_sqlite.BindText(insertStmt, 6, jsonChoch);
      
      if(StringLen(jsonOb) == 0)
         m_sqlite.BindNull(insertStmt, 7);
      else
         m_sqlite.BindText(insertStmt, 7, jsonOb);
      
      if(StringLen(error) == 0)
         m_sqlite.BindNull(insertStmt, 8);
      else
         m_sqlite.BindText(insertStmt, 8, error);
      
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
}
```

### 3. Atualizar `CreateTablesIfNotExists`

Adicionar criação da tabela `symbol_status_history`:

```cpp
// Criar tabela symbol_status_history
string sqlStatusHistory = "CREATE TABLE IF NOT EXISTS symbol_status_history ("
                         "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                         "symbol TEXT NOT NULL, "
                         "stage TEXT NOT NULL, "
                         "message TEXT, "
                         "created_at TEXT NOT NULL)";

if(!m_sqlite.ExecuteSQL(sqlStatusHistory, errorMsg))
{
   Print("ERRO ao criar tabela symbol_status_history: ", errorMsg);
}

// Criar índice
m_sqlite.ExecuteSQL("CREATE INDEX IF NOT EXISTS idx_symbol_created ON symbol_status_history(symbol, created_at)", errorMsg);
```

## Resumo das Mudanças

### Arquivo: `DatabaseLogger.mqh`

1. ✅ Adicionar método `InsertStatusHistory()` na classe
2. ✅ Modificar `UpdateRobotStatus()` para:
   - Ler stage anterior do `symbol_robot_status`
   - Comparar com stage novo
   - Se diferente, inserir no histórico
   - Atualizar `symbol_robot_status` com `WHERE symbol = ?`
3. ✅ Atualizar `CreateTablesIfNotExists()` para criar `symbol_status_history`

### Lógica de Inserção no Histórico

- **Só insere** quando o `stage` muda
- **Não insere** se o `stage` for igual ao anterior (evita poluição)
- **Sempre usa** `Symbol()` para identificar o símbolo atual
- **Inclui** a mensagem quando disponível

## Exemplo de Uso

O EA continua chamando `UpdateRobotStatus()` normalmente:

```cpp
// Exemplo: Escaneando HTF
dbLogger.UpdateRobotStatus("scanning_htf", "Buscando POIs no HTF");

// Exemplo: POI detectado (stage mudou, será inserido no histórico)
dbLogger.UpdateRobotStatus("in_poi", "Preço dentro da zona POI", poiJson);

// Exemplo: Ainda em POI, mas com mensagem diferente (NÃO insere no histórico)
dbLogger.UpdateRobotStatus("in_poi", "Aguardando confirmação de volume", poiJson);
```

## Resultado

Após essas mudanças:

1. ✅ Cada mudança de etapa é registrada em `symbol_status_history`
2. ✅ O gráfico no painel Laravel mostra a cronologia das etapas
3. ✅ Cada símbolo tem seu próprio histórico independente
4. ✅ O histórico não é poluído com registros duplicados (só quando muda)

