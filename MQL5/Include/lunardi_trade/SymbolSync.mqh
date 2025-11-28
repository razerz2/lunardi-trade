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
   datetime ParseDateTimeString(string dateStr);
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
   Print("[SymbolSync] Inicializando sincronização de símbolos...");
   Print("[SymbolSync] Caminho do banco: ", dbPath);
   
   m_dbPath = dbPath;
   
   // Abrir conexão com SQLite
   Print("[SymbolSync] Abrindo conexão com SQLite...");
   if(!m_sqlite.Open(dbPath))
   {
      Print("ERRO: Falha ao abrir banco SQLite para sincronização: ", dbPath);
      Print("      Verifique se o caminho está correto e se há permissões de escrita");
      return false;
   }
   Print("[SymbolSync] ✓ Conexão com SQLite aberta com sucesso");
   
   // Criar tabelas se não existirem
   Print("[SymbolSync] Verificando/criando tabelas necessárias...");
   if(!CreateTablesIfNotExists())
   {
      Print("ERRO: Falha ao criar tabelas para sincronização");
      return false;
   }
   Print("[SymbolSync] ✓ Tabelas verificadas/criadas");
   Print("[SymbolSync] Inicialização concluída com sucesso");
   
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
   
   Print("[SymbolSync] ========================================");
   Print("[SymbolSync] INICIANDO SINCRONIZAÇÃO DE SÍMBOLOS");
   Print("[SymbolSync] ========================================");
   Print("[SymbolSync] Total de símbolos no Market Watch: ", totalSymbols);
   Print("[SymbolSync] Data/Hora: ", now);
   
   int syncedCount = 0;
   int errorCount = 0;
   
   // Loop através de todos os símbolos
   for(int i = 0; i < totalSymbols; i++)
   {
      string symbolName = SymbolName(i, true);
      
      if(StringLen(symbolName) == 0)
         continue;
      
      // Verificar se o símbolo já existe
      string checkSQL = "SELECT COUNT(*) FROM trading_symbols WHERE symbol = ?";
      int checkStmt = 0;
      bool exists = false;
      
      if(m_sqlite.Prepare(checkSQL, checkStmt))
      {
         m_sqlite.BindText(checkStmt, 1, symbolName);
         
         if(m_sqlite.Step(checkStmt))
         {
            long count = m_sqlite.GetColumnInt64(checkStmt, 0);
            exists = (count > 0);
         }
         
         m_sqlite.Finalize(checkStmt);
      }
      
      // Se existe, fazer UPDATE
      if(exists)
      {
         string updateSQL = "UPDATE trading_symbols SET last_synced_at = ?, updated_at = ? WHERE symbol = ?";
         int updateStmt = 0;
         
         if(m_sqlite.Prepare(updateSQL, updateStmt))
         {
            m_sqlite.BindText(updateStmt, 1, now);
            m_sqlite.BindText(updateStmt, 2, now);
            m_sqlite.BindText(updateStmt, 3, symbolName);
            
            if(m_sqlite.Step(updateStmt))
            {
               syncedCount++;
            }
            else
            {
               Print("ERRO ao executar UPDATE de símbolo ", symbolName, ": ", m_sqlite.GetLastError());
               errorCount++;
            }
            
            m_sqlite.Finalize(updateStmt);
         }
         else
         {
            Print("ERRO ao preparar UPDATE de símbolo ", symbolName, ": ", m_sqlite.GetLastError());
            errorCount++;
         }
      }
      // Se não existe, inserir novo registro
      else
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
   
   Print("[SymbolSync] ========================================");
   Print("[SymbolSync] SINCRONIZAÇÃO CONCLUÍDA");
   Print("[SymbolSync] ========================================");
   Print("[SymbolSync] Símbolos sincronizados: ", syncedCount);
   Print("[SymbolSync] Erros encontrados: ", errorCount);
   Print("[SymbolSync] Taxa de sucesso: ", (totalSymbols > 0 ? DoubleToString((syncedCount * 100.0) / totalSymbols, 2) : "0.00"), "%");
   Print("[SymbolSync] ========================================");
   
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
   // Ler o campo 'value' que contém a data do pedido (salvo pelo Laravel)
   // e também o 'updated_at' para comparação
   string sql = "SELECT value, updated_at FROM system_flags WHERE key = 'request_symbols_resync'";
   int stmt = 0;
   
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar SELECT de request_symbols_resync: ", m_sqlite.GetLastError());
      return false;
   }
   
   if(m_sqlite.Step(stmt))
   {
      // Ler o campo 'value' que contém a data do pedido
      string requestDateStr = m_sqlite.GetColumnText(stmt, 0);
      string updatedAtStr = m_sqlite.GetColumnText(stmt, 1);
      m_sqlite.Finalize(stmt);
      
      // Usar o campo 'value' se disponível, senão usar 'updated_at'
      string dateStr = (StringLen(requestDateStr) > 0) ? requestDateStr : updatedAtStr;
      
      if(StringLen(dateStr) == 0)
      {
         Print("AVISO: Campo de data vazio na flag request_symbols_resync");
         return false;
      }
      
      // Converter string para datetime usando função auxiliar
      datetime requestDate = ParseDateTimeString(dateStr);
      
      // Se a conversão falhou, não processar
      if(requestDate == 0)
      {
         Print("ERRO: Falha ao converter data do pedido: ", dateStr);
         return false;
      }
      
      // Se é a primeira verificação (m_lastResyncProcessed == 0), 
      // verificar se há uma flag de última sincronização processada
      if(m_lastResyncProcessed == 0)
      {
         // Tentar ler a última sincronização processada para evitar processar pedidos antigos
         string lastSyncSQL = "SELECT value FROM system_flags WHERE key = 'symbols_resynced_at'";
         int lastSyncStmt = 0;
         
         if(m_sqlite.Prepare(lastSyncSQL, lastSyncStmt))
         {
            if(m_sqlite.Step(lastSyncStmt))
            {
               string lastSyncStr = m_sqlite.GetColumnText(lastSyncStmt, 0);
               datetime lastSync = ParseDateTimeString(lastSyncStr);
               if(lastSync > 0)
               {
                  m_lastResyncProcessed = lastSync;
                  Print("Última sincronização encontrada: ", lastSyncStr);
               }
            }
            m_sqlite.Finalize(lastSyncStmt);
         }
         
         // Se ainda não há última sincronização, considerar qualquer pedido como novo
         // mas usar a data do pedido menos 1 segundo para garantir que seja processado
         if(m_lastResyncProcessed == 0)
         {
            m_lastResyncProcessed = requestDate - 1;
            Print("Primeira verificação - processando pedido: ", dateStr);
            return true;
         }
      }
      
      // Se a última vez que processamos foi antes desta atualização, há novo pedido
      if(requestDate > m_lastResyncProcessed)
      {
         Print("Pedido de resincronização detectado. Data do pedido: ", dateStr, " (última processada: ", FormatDateTime(m_lastResyncProcessed), ")");
         m_lastResyncProcessed = requestDate;
         return true;
      }
      else
      {
         Print("Pedido de resincronização já processado. Data do pedido: ", dateStr, " (última processada: ", FormatDateTime(m_lastResyncProcessed), ")");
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

//+------------------------------------------------------------------+
//| Converter string de data para datetime (suporta vários formatos)|
//+------------------------------------------------------------------+
datetime CSymbolSync::ParseDateTimeString(string dateStr)
{
   if(StringLen(dateStr) == 0)
      return 0;
   
   // Tentar conversão direta (formato padrão: "YYYY-MM-DD HH:MM:SS")
   datetime dt = StringToTime(dateStr);
   
   if(dt > 0)
      return dt;
   
   // Se falhou, tentar formatos alternativos
   // Formato com ponto: "YYYY.MM.DD HH:MM:SS"
   string altStr = dateStr;
   StringReplace(altStr, "-", ".");
   dt = StringToTime(altStr);
   
   if(dt > 0)
      return dt;
   
   // Tentar parse manual se necessário
   // Formato esperado: "YYYY-MM-DD HH:MM:SS"
   string parts[];
   int count = StringSplit(dateStr, ' ', parts);
   
   if(count == 2)
   {
      string datePart = parts[0];
      string timePart = parts[1];
      
      string dateParts[];
      int dateCount = StringSplit(datePart, '-', dateParts);
      
      if(dateCount == 3)
      {
         string timeParts[];
         int timeCount = StringSplit(timePart, ':', timeParts);
         
         if(timeCount == 3)
         {
            MqlDateTime mdt;
            mdt.year = (int)StringToInteger(dateParts[0]);
            mdt.mon = (int)StringToInteger(dateParts[1]);
            mdt.day = (int)StringToInteger(dateParts[2]);
            mdt.hour = (int)StringToInteger(timeParts[0]);
            mdt.min = (int)StringToInteger(timeParts[1]);
            mdt.sec = (int)StringToInteger(timeParts[2]);
            mdt.day_of_week = 0;
            mdt.day_of_year = 0;
            
            return StructToTime(mdt);
         }
      }
   }
   
   return 0;
}

