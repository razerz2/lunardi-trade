//+------------------------------------------------------------------+
//|                                              DatabaseLogger.mqh  |
//|                  Sistema de log e registro de trades - SQLite    |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

#include <lunardi_trade/SQLiteWrapper.mqh>

//+------------------------------------------------------------------+
//| Classe para registrar trades e logs no banco SQLite              |
//+------------------------------------------------------------------+
class CDatabaseLogger
{
private:
   CSQLiteWrapper m_sqlite;
   string m_dbPath;
   
public:
   CDatabaseLogger();
   ~CDatabaseLogger();
   
   bool Initialize(string dbPath);
   void CreateTablesIfNotExists();
   
   void LogTradeOpened(ulong ticket, string symbol, string direction, double lotSize,
                       double entryPrice, double stopLoss, double takeProfit,
                       string htfTimeframe, string ltfTimeframe, string poiType,
                       string volumeSignal, string setupDescription);
   
   void LogTradeClosed(ulong ticket, double exitPrice, double profit);
   
   void LogMessage(string level, string message);
   
   void UpdateRobotStatus(string stage, string message = "", string jsonPoi = "", 
                          string volume = "", string jsonChoch = "", string jsonOb = "", 
                          string error = "");
   
private:
   string EscapeString(string str);
   string FormatDateTime(datetime dt);
   bool ExecuteSQL(string sql);
};

//+------------------------------------------------------------------+
//| Construtor                                                       |
//+------------------------------------------------------------------+
CDatabaseLogger::CDatabaseLogger()
{
   m_dbPath = "";
}

//+------------------------------------------------------------------+
//| Destrutor                                                        |
//+------------------------------------------------------------------+
CDatabaseLogger::~CDatabaseLogger()
{
   m_sqlite.Close();
}

//+------------------------------------------------------------------+
//| Inicializar com caminho do banco                                 |
//+------------------------------------------------------------------+
bool CDatabaseLogger::Initialize(string dbPath)
{
   m_dbPath = dbPath;
   
   // Abrir conexão com SQLite
   if(!m_sqlite.Open(dbPath))
   {
      Print("ERRO: Falha ao abrir banco SQLite: ", dbPath);
      return false;
   }
   
   // Criar tabelas se não existirem
   CreateTablesIfNotExists();
   
   return true;
}

//+------------------------------------------------------------------+
//| Criar tabelas no banco se não existirem                         |
//+------------------------------------------------------------------+
void CDatabaseLogger::CreateTablesIfNotExists()
{
   string errorMsg = "";
   
   // Criar tabela trades
   string sqlTrades = "CREATE TABLE IF NOT EXISTS trades ("
                     "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                     "ticket INTEGER NOT NULL, "
                     "symbol TEXT NOT NULL, "
                     "direction TEXT NOT NULL, "
                     "lot_size REAL NOT NULL, "
                     "entry_price REAL NOT NULL, "
                     "stop_loss REAL NOT NULL, "
                     "take_profit REAL NOT NULL, "
                     "exit_price REAL, "
                     "profit REAL, "
                     "htf_timeframe TEXT NOT NULL, "
                     "ltf_timeframe TEXT NOT NULL, "
                     "poi_type TEXT NOT NULL, "
                     "volume_signal TEXT, "
                     "setup_description TEXT, "
                     "opened_at TEXT NOT NULL, "
                     "closed_at TEXT, "
                     "created_at TEXT, "
                     "updated_at TEXT)";
   
   if(!m_sqlite.ExecuteSQL(sqlTrades, errorMsg))
   {
      Print("ERRO ao criar tabela trades: ", errorMsg);
   }
   
   // Criar tabela logs
   string sqlLogs = "CREATE TABLE IF NOT EXISTS log_entries ("
                   "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                   "level TEXT NOT NULL, "
                   "message TEXT NOT NULL, "
                   "created_at TEXT NOT NULL)";
   
   if(!m_sqlite.ExecuteSQL(sqlLogs, errorMsg))
   {
      Print("ERRO ao criar tabela log_entries: ", errorMsg);
   }
   
   // Criar tabela robot_status
   string sqlRobotStatus = "CREATE TABLE IF NOT EXISTS robot_status ("
                          "id INTEGER PRIMARY KEY, "
                          "current_stage TEXT, "
                          "message TEXT, "
                          "last_poi TEXT, "
                          "last_volume_signal TEXT, "
                          "last_choch TEXT, "
                          "last_ob TEXT, "
                          "last_error TEXT, "
                          "created_at TEXT, "
                          "updated_at TEXT)";
   
   if(!m_sqlite.ExecuteSQL(sqlRobotStatus, errorMsg))
   {
      Print("ERRO ao criar tabela robot_status: ", errorMsg);
   }
   
   // Criar registro inicial se não existir
   string sqlInitStatus = "INSERT OR IGNORE INTO robot_status (id, current_stage, message, created_at, updated_at) "
                         "VALUES (1, 'idle', 'Aguardando primeiros dados do EA', datetime('now'), datetime('now'))";
   m_sqlite.ExecuteSQL(sqlInitStatus, errorMsg);
   
   // Criar índices
   m_sqlite.ExecuteSQL("CREATE INDEX IF NOT EXISTS idx_trades_ticket ON trades(ticket)", errorMsg);
   m_sqlite.ExecuteSQL("CREATE INDEX IF NOT EXISTS idx_trades_opened_at ON trades(opened_at)", errorMsg);
   m_sqlite.ExecuteSQL("CREATE INDEX IF NOT EXISTS idx_log_entries_created_at ON log_entries(created_at)", errorMsg);
}

//+------------------------------------------------------------------+
//| Registrar trade aberto                                           |
//+------------------------------------------------------------------+
void CDatabaseLogger::LogTradeOpened(ulong ticket, string symbol, string direction, double lotSize,
                                     double entryPrice, double stopLoss, double takeProfit,
                                     string htfTimeframe, string ltfTimeframe, string poiType,
                                     string volumeSignal, string setupDescription)
{
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   
   // Preparar SQL INSERT usando prepared statement
   string sql = "INSERT INTO trades (ticket, symbol, direction, lot_size, entry_price, stop_loss, "
                "take_profit, exit_price, profit, htf_timeframe, ltf_timeframe, poi_type, "
                "volume_signal, setup_description, opened_at, created_at, updated_at) "
                "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
   
   int stmt = 0;
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar INSERT de trade: ", m_sqlite.GetLastError());
      return;
   }
   
   // Bind parâmetros
   m_sqlite.BindInt64(stmt, 1, (long)ticket);
   m_sqlite.BindText(stmt, 2, symbol);
   m_sqlite.BindText(stmt, 3, direction);
   m_sqlite.BindDouble(stmt, 4, lotSize);
   m_sqlite.BindDouble(stmt, 5, entryPrice);
   m_sqlite.BindDouble(stmt, 6, stopLoss);
   m_sqlite.BindDouble(stmt, 7, takeProfit);
   m_sqlite.BindNull(stmt, 8); // exit_price
   m_sqlite.BindNull(stmt, 9); // profit
   m_sqlite.BindText(stmt, 10, htfTimeframe);
   m_sqlite.BindText(stmt, 11, ltfTimeframe);
   m_sqlite.BindText(stmt, 12, poiType);
   m_sqlite.BindText(stmt, 13, volumeSignal);
   m_sqlite.BindText(stmt, 14, setupDescription);
   m_sqlite.BindText(stmt, 15, now);
   m_sqlite.BindText(stmt, 16, now);
   m_sqlite.BindText(stmt, 17, now);
   
   // Executar
   if(!m_sqlite.Step(stmt))
   {
      Print("ERRO ao executar INSERT de trade: ", m_sqlite.GetLastError());
   }
   else
   {
      long id = m_sqlite.GetLastInsertRowID();
      LogMessage("info", StringFormat("Trade aberto registrado: ID=%d | Ticket=%I64u | %s | %s", 
                                     id, ticket, symbol, direction));
   }
   
   m_sqlite.Finalize(stmt);
}

//+------------------------------------------------------------------+
//| Registrar trade fechado                                          |
//+------------------------------------------------------------------+
void CDatabaseLogger::LogTradeClosed(ulong ticket, double exitPrice, double profit)
{
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   
   // Atualizar trade existente
   string sql = "UPDATE trades SET exit_price = ?, profit = ?, closed_at = ?, updated_at = ? "
                "WHERE ticket = ?";
   
   int stmt = 0;
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar UPDATE de trade: ", m_sqlite.GetLastError());
      return;
   }
   
   // Bind parâmetros
   m_sqlite.BindDouble(stmt, 1, exitPrice);
   m_sqlite.BindDouble(stmt, 2, profit);
   m_sqlite.BindText(stmt, 3, now);
   m_sqlite.BindText(stmt, 4, now);
   m_sqlite.BindInt64(stmt, 5, (long)ticket);
   
   // Executar
   if(!m_sqlite.Step(stmt))
   {
      Print("ERRO ao executar UPDATE de trade: ", m_sqlite.GetLastError());
   }
   else
   {
      LogMessage("info", StringFormat("Trade fechado registrado: Ticket=%I64u | Profit=%.2f", 
                                     ticket, profit));
   }
   
   m_sqlite.Finalize(stmt);
}

//+------------------------------------------------------------------+
//| Registrar mensagem de log                                        |
//+------------------------------------------------------------------+
void CDatabaseLogger::LogMessage(string level, string message)
{
   // Log no terminal do MT5
   Print("[", level, "] ", message);
   
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   
   // Inserir log no banco
   string sql = "INSERT INTO log_entries (level, message, created_at) VALUES (?, ?, ?)";
   
   int stmt = 0;
   if(!m_sqlite.Prepare(sql, stmt))
   {
      // Se falhar, apenas imprime no terminal
      return;
   }
   
   // Bind parâmetros
   m_sqlite.BindText(stmt, 1, level);
   m_sqlite.BindText(stmt, 2, EscapeString(message));
   m_sqlite.BindText(stmt, 3, now);
   
   // Executar
   m_sqlite.Step(stmt);
   m_sqlite.Finalize(stmt);
}

//+------------------------------------------------------------------+
//| Escapar string para SQL                                          |
//+------------------------------------------------------------------+
string CDatabaseLogger::EscapeString(string str)
{
   return m_sqlite.EscapeString(str);
}

//+------------------------------------------------------------------+
//| Formatar data/hora para string                                   |
//+------------------------------------------------------------------+
string CDatabaseLogger::FormatDateTime(datetime dt)
{
   MqlDateTime mdt;
   TimeToStruct(dt, mdt);
   
   return StringFormat("%04d-%02d-%02d %02d:%02d:%02d",
                       mdt.year, mdt.mon, mdt.day,
                       mdt.hour, mdt.min, mdt.sec);
}

//+------------------------------------------------------------------+
//| Executar SQL simples                                             |
//+------------------------------------------------------------------+
bool CDatabaseLogger::ExecuteSQL(string sql)
{
   string errorMsg = "";
   return m_sqlite.ExecuteSQL(sql, errorMsg);
}

//+------------------------------------------------------------------+
//| Atualizar status do robô                                         |
//+------------------------------------------------------------------+
void CDatabaseLogger::UpdateRobotStatus(string stage, string message = "", string jsonPoi = "", 
                                        string volume = "", string jsonChoch = "", string jsonOb = "", 
                                        string error = "")
{
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   
   // Preparar UPDATE
   string sql = "UPDATE robot_status SET "
                "current_stage = ?, "
                "message = ?, "
                "last_poi = ?, "
                "last_volume_signal = ?, "
                "last_choch = ?, "
                "last_ob = ?, "
                "last_error = ?, "
                "updated_at = ? "
                "WHERE id = 1";
   
   int stmt = 0;
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar UPDATE de robot_status: ", m_sqlite.GetLastError());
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
   
   // Executar
   if(!m_sqlite.Step(stmt))
   {
      // Se UPDATE não afetou nenhuma linha, tentar INSERT
      m_sqlite.Finalize(stmt);
      
      string insertSQL = "INSERT INTO robot_status (id, current_stage, message, last_poi, "
                        "last_volume_signal, last_choch, last_ob, last_error, created_at, updated_at) "
                        "VALUES (1, '" + EscapeString(stage) + "', '" + EscapeString(message) + "', "
                        + (StringLen(jsonPoi) > 0 ? "'" + EscapeString(jsonPoi) + "'" : "NULL") + ", "
                        + (StringLen(volume) > 0 ? "'" + EscapeString(volume) + "'" : "NULL") + ", "
                        + (StringLen(jsonChoch) > 0 ? "'" + EscapeString(jsonChoch) + "'" : "NULL") + ", "
                        + (StringLen(jsonOb) > 0 ? "'" + EscapeString(jsonOb) + "'" : "NULL") + ", "
                        + (StringLen(error) > 0 ? "'" + EscapeString(error) + "'" : "NULL") + ", "
                        + "'" + now + "', '" + now + "')";
      
      if(!m_sqlite.ExecuteSQL(insertSQL, errorMsg))
      {
         Print("ERRO ao inserir robot_status: ", errorMsg);
      }
   }
   else
   {
      m_sqlite.Finalize(stmt);
   }
}
