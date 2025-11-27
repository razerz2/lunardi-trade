//+------------------------------------------------------------------+
//|                                               SymbolSync.mqh     |
//|              Sincronização de símbolos do MT5 para SQLite       |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

#include <lunardi_trade/SQLiteWrapper.mqh>

//+------------------------------------------------------------------+
//| Classe para sincronizar símbolos do MetaTrader com SQLite      |
//+------------------------------------------------------------------+
class CSymbolSync
{
private:
   CSQLiteWrapper m_sqlite;
   string m_dbPath;
   datetime m_lastSyncCheck;
   datetime m_lastResyncProcessed;
   
public:
   CSymbolSync();
   ~CSymbolSync();
   
   bool Initialize(string dbPath);
   void SyncAllSymbolsToDatabase();
   bool IsSymbolResyncRequested();
   void ClearSymbolResyncRequest();
   
private:
   string FormatDateTime(datetime dt);
   bool CreateTablesIfNotExists();
};

//+------------------------------------------------------------------+
//| Construtor                                                       |
//+------------------------------------------------------------------+
CSymbolSync::CSymbolSync()
{
   m_dbPath = "";
   m_lastSyncCheck = 0;
   m_lastResyncProcessed = 0;
}

//+------------------------------------------------------------------+
//| Destrutor                                                        |
//+------------------------------------------------------------------+
CSymbolSync::~CSymbolSync()
{
   m_sqlite.Close();
}

//+------------------------------------------------------------------+
//| Inicializar com caminho do banco                                 |
//+------------------------------------------------------------------+
bool CSymbolSync::Initialize(string dbPath)
{
   m_dbPath = dbPath;
   
   // Abrir conexão com SQLite
   if(!m_sqlite.Open(dbPath))
   {
      Print("ERRO: Falha ao abrir banco SQLite para sincronização: ", dbPath);
      return false;
   }
   
   // Criar tabelas se não existirem
   if(!CreateTablesIfNotExists())
   {
      Print("ERRO: Falha ao criar tabelas para sincronização");
      return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| Criar tabelas necessárias                                        |
//+------------------------------------------------------------------+
bool CSymbolSync::CreateTablesIfNotExists()
{
   string errorMsg = "";
   
   // Criar tabela trading_symbols
   string sqlTradingSymbols = "CREATE TABLE IF NOT EXISTS trading_symbols ("
                              "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                              "symbol TEXT NOT NULL UNIQUE, "
                              "description TEXT, "
                              "is_enabled INTEGER NOT NULL DEFAULT 1, "
                              "is_visible_in_dashboard INTEGER NOT NULL DEFAULT 1, "
                              "last_synced_at TEXT, "
                              "created_at TEXT, "
                              "updated_at TEXT)";
   
   if(!m_sqlite.ExecuteSQL(sqlTradingSymbols, errorMsg))
   {
      Print("ERRO ao criar tabela trading_symbols: ", errorMsg);
      return false;
   }
   
   // Criar tabela system_flags
   string sqlSystemFlags = "CREATE TABLE IF NOT EXISTS system_flags ("
                          "key TEXT PRIMARY KEY, "
                          "value TEXT, "
                          "updated_at TEXT NOT NULL)";
   
   if(!m_sqlite.ExecuteSQL(sqlSystemFlags, errorMsg))
   {
      Print("ERRO ao criar tabela system_flags: ", errorMsg);
      return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| Sincronizar todos os símbolos do MT5 para o banco               |
//+------------------------------------------------------------------+
void CSymbolSync::SyncAllSymbolsToDatabase()
{
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   
   // Obter total de símbolos disponíveis no Market Watch
   int totalSymbols = SymbolsTotal(true);
   
   if(totalSymbols <= 0)
   {
      Print("AVISO: Nenhum símbolo encontrado no Market Watch");
      return;
   }
   
   Print("Iniciando sincronização de ", totalSymbols, " símbolos...");
   
   int syncedCount = 0;
   int errorCount = 0;
   
   // Loop através de todos os símbolos
   for(int i = 0; i < totalSymbols; i++)
   {
      string symbolName = SymbolName(i, true);
      
      if(StringLen(symbolName) == 0)
         continue;
      
      // Tentar UPDATE primeiro (se o símbolo já existe)
      string updateSQL = "UPDATE trading_symbols SET last_synced_at = ?, updated_at = ? WHERE symbol = ?";
      int updateStmt = 0;
      bool updated = false;
      
      if(m_sqlite.Prepare(updateSQL, updateStmt))
      {
         m_sqlite.BindText(updateStmt, 1, now);
         m_sqlite.BindText(updateStmt, 2, now);
         m_sqlite.BindText(updateStmt, 3, symbolName);
         
         if(m_sqlite.Step(updateStmt))
         {
            updated = true;
            syncedCount++;
         }
         
         m_sqlite.Finalize(updateStmt);
      }
      
      // Se não atualizou, inserir novo registro
      if(!updated)
      {
         string insertSQL = "INSERT INTO trading_symbols (symbol, last_synced_at, created_at, updated_at) "
                           "VALUES (?, ?, ?, ?)";
         int insertStmt = 0;
         
         if(m_sqlite.Prepare(insertSQL, insertStmt))
         {
            m_sqlite.BindText(insertStmt, 1, symbolName);
            m_sqlite.BindText(insertStmt, 2, now);
            m_sqlite.BindText(insertStmt, 3, now);
            m_sqlite.BindText(insertStmt, 4, now);
            
            if(m_sqlite.Step(insertStmt))
            {
               syncedCount++;
            }
            else
            {
               Print("ERRO ao executar INSERT de símbolo ", symbolName, ": ", m_sqlite.GetLastError());
               errorCount++;
            }
            
            m_sqlite.Finalize(insertStmt);
         }
         else
         {
            Print("ERRO ao preparar INSERT de símbolo ", symbolName, ": ", m_sqlite.GetLastError());
            errorCount++;
         }
      }
   }
   
   Print("Sincronização concluída: ", syncedCount, " símbolos sincronizados, ", errorCount, " erros");
   
   // Atualizar flag de última sincronização processada
   string updateFlagSQL = "UPDATE system_flags SET value = ?, updated_at = ? WHERE key = 'symbols_resynced_at'";
   int flagStmt = 0;
   bool flagUpdated = false;
   
   if(m_sqlite.Prepare(updateFlagSQL, flagStmt))
   {
      m_sqlite.BindText(flagStmt, 1, now);
      m_sqlite.BindText(flagStmt, 2, now);
      
      if(m_sqlite.Step(flagStmt))
      {
         flagUpdated = true;
      }
      
      m_sqlite.Finalize(flagStmt);
   }
   
   // Se não atualizou, inserir novo registro
   if(!flagUpdated)
   {
      string errorMsg = "";
      string insertFlagSQL = "INSERT INTO system_flags (key, value, updated_at) VALUES ('symbols_resynced_at', '" + 
                            m_sqlite.EscapeString(now) + "', '" + now + "')";
      m_sqlite.ExecuteSQL(insertFlagSQL, errorMsg);
   }
}

//+------------------------------------------------------------------+
//| Verificar se há pedido de resincronização                       |
//+------------------------------------------------------------------+
bool CSymbolSync::IsSymbolResyncRequested()
{
   string sql = "SELECT updated_at FROM system_flags WHERE key = 'request_symbols_resync'";
   int stmt = 0;
   
   if(!m_sqlite.Prepare(sql, stmt))
   {
      return false;
   }
   
   if(m_sqlite.Step(stmt))
   {
      string updatedAtStr = m_sqlite.GetColumnText(stmt, 0);
      m_sqlite.Finalize(stmt);
      
      // Converter string para datetime
      // Formato esperado: "YYYY-MM-DD HH:MM:SS"
      datetime updatedAt = StringToTime(updatedAtStr);
      
      // Se a última vez que processamos foi antes desta atualização, há novo pedido
      if(updatedAt > m_lastResyncProcessed)
      {
         m_lastResyncProcessed = updatedAt;
         return true;
      }
   }
   else
   {
      m_sqlite.Finalize(stmt);
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Limpar pedido de resincronização (opcional)                    |
//+------------------------------------------------------------------+
void CSymbolSync::ClearSymbolResyncRequest()
{
   // Não vamos limpar, apenas processar quando detectado
   // O painel pode manter a flag para histórico
}

//+------------------------------------------------------------------+
//| Formatar data/hora para string                                   |
//+------------------------------------------------------------------+
string CSymbolSync::FormatDateTime(datetime dt)
{
   MqlDateTime mdt;
   TimeToStruct(dt, mdt);
   
   return StringFormat("%04d-%02d-%02d %02d:%02d:%02d",
                       mdt.year, mdt.mon, mdt.day,
                       mdt.hour, mdt.min, mdt.sec);
}

