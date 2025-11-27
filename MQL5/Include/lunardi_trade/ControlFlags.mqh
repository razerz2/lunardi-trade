//+------------------------------------------------------------------+
//|                                               ControlFlags.mqh   |
//|                  Gerenciamento de controle do robô via SQLite    |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

#include <lunardi_trade/SQLiteWrapper.mqh>

//+------------------------------------------------------------------+
//| Classe para gerenciar flags de controle do robô via SQLite      |
//+------------------------------------------------------------------+
class CControlFlags
{
private:
   CSQLiteWrapper m_sqlite;
   string m_dbPath;
   string m_lastStatus;
   datetime m_lastCheck;
   
public:
   CControlFlags();
   ~CControlFlags();
   
   bool Initialize(string dbPath);
   string GetTradingStatus();
   bool SetTradingStatus(string status);
   bool EnsureInitialFlag();
   
private:
   string ReadStatusFromDB();
   bool WriteStatusToDB(string status);
   string FormatDateTime(datetime dt);
};

//+------------------------------------------------------------------+
//| Construtor                                                       |
//+------------------------------------------------------------------+
CControlFlags::CControlFlags()
{
   m_dbPath = "";
   m_lastStatus = "stop";
   m_lastCheck = 0;
}

//+------------------------------------------------------------------+
//| Destrutor                                                        |
//+------------------------------------------------------------------+
CControlFlags::~CControlFlags()
{
   m_sqlite.Close();
}

//+------------------------------------------------------------------+
//| Inicializar com caminho do banco                                 |
//+------------------------------------------------------------------+
bool CControlFlags::Initialize(string dbPath)
{
   m_dbPath = dbPath;
   
   // Abrir conexão com SQLite
   if(!m_sqlite.Open(dbPath))
   {
      Print("ERRO: Falha ao abrir banco SQLite para controle: ", dbPath);
      return false;
   }
   
   // Criar tabela control_flags se não existir
   string errorMsg = "";
   string sql = "CREATE TABLE IF NOT EXISTS control_flags ("
                "id INTEGER PRIMARY KEY, "
                "trading_status TEXT NOT NULL DEFAULT 'stop', "
                "updated_at TEXT NOT NULL)";
   
   if(!m_sqlite.ExecuteSQL(sql, errorMsg))
   {
      Print("ERRO ao criar tabela control_flags: ", errorMsg);
      return false;
   }
   
   return EnsureInitialFlag();
}

//+------------------------------------------------------------------+
//| Garantir que existe registro inicial no banco                    |
//+------------------------------------------------------------------+
bool CControlFlags::EnsureInitialFlag()
{
   // Verificar se existe registro com id=1
   string sql = "SELECT trading_status FROM control_flags WHERE id = 1";
   int stmt = 0;
   
   if(!m_sqlite.Prepare(sql, stmt))
   {
      // Se não conseguir preparar, tentar inserir registro inicial
      string errorMsg = "";
      string now = FormatDateTime(TimeCurrent());
      string insertSQL = "INSERT INTO control_flags (id, trading_status, updated_at) VALUES (1, 'stop', '" + now + "')";
      
      if(!m_sqlite.ExecuteSQL(insertSQL, errorMsg))
      {
         Print("ERRO ao criar registro inicial de controle: ", errorMsg);
         return false;
      }
      
      m_lastStatus = "stop";
      return true;
   }
   
   // Tentar ler registro existente
   if(m_sqlite.Step(stmt))
   {
      m_lastStatus = m_sqlite.GetColumnText(stmt, 0);
      m_sqlite.Finalize(stmt);
      
      if(StringLen(m_lastStatus) == 0)
         m_lastStatus = "stop";
      
      return true;
   }
   
   // Se não encontrou registro, criar
   m_sqlite.Finalize(stmt);
   
   string errorMsg = "";
   string now = FormatDateTime(TimeCurrent());
   string insertSQL = "INSERT INTO control_flags (id, trading_status, updated_at) VALUES (1, 'stop', '" + now + "')";
   
   if(!m_sqlite.ExecuteSQL(insertSQL, errorMsg))
   {
      Print("ERRO ao criar registro inicial de controle: ", errorMsg);
      return false;
   }
   
   m_lastStatus = "stop";
   return true;
}

//+------------------------------------------------------------------+
//| Obter status de trading do banco                                 |
//+------------------------------------------------------------------+
string CControlFlags::GetTradingStatus()
{
   // Verificar a cada 5 segundos no mínimo para não sobrecarregar
   if(TimeCurrent() - m_lastCheck < 5)
      return m_lastStatus;
   
   m_lastStatus = ReadStatusFromDB();
   m_lastCheck = TimeCurrent();
   
   return m_lastStatus;
}

//+------------------------------------------------------------------+
//| Ler status do banco SQLite                                       |
//+------------------------------------------------------------------+
string CControlFlags::ReadStatusFromDB()
{
   string sql = "SELECT trading_status FROM control_flags WHERE id = 1";
   int stmt = 0;
   
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar SELECT de status: ", m_sqlite.GetLastError());
      return "stop";
   }
   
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
   }
   
   return "stop";
}

//+------------------------------------------------------------------+
//| Definir status de trading no banco                               |
//+------------------------------------------------------------------+
bool CControlFlags::SetTradingStatus(string status)
{
   if(status != "start" && status != "stop" && status != "restart")
      return false;
   
   return WriteStatusToDB(status);
}

//+------------------------------------------------------------------+
//| Escrever status no banco SQLite                                  |
//+------------------------------------------------------------------+
bool CControlFlags::WriteStatusToDB(string status)
{
   string now = FormatDateTime(TimeCurrent());
   
   // Tentar UPDATE primeiro
   string sql = "UPDATE control_flags SET trading_status = ?, updated_at = ? WHERE id = 1";
   int stmt = 0;
   
   if(!m_sqlite.Prepare(sql, stmt))
   {
      Print("ERRO ao preparar UPDATE de status: ", m_sqlite.GetLastError());
      return false;
   }
   
   m_sqlite.BindText(stmt, 1, status);
   m_sqlite.BindText(stmt, 2, now);
   
   bool success = m_sqlite.Step(stmt);
   m_sqlite.Finalize(stmt);
   
   // Verificar se alguma linha foi afetada
   // Se não, significa que o registro não existe, então criar
   if(!success)
   {
      // Tentar INSERT
      string errorMsg = "";
      string insertSQL = "INSERT INTO control_flags (id, trading_status, updated_at) VALUES (1, '" + 
                        m_sqlite.EscapeString(status) + "', '" + now + "')";
      
      if(m_sqlite.ExecuteSQL(insertSQL, errorMsg))
      {
         m_lastStatus = status;
         return true;
      }
      
      Print("ERRO ao inserir status: ", errorMsg);
      return false;
   }
   
   m_lastStatus = status;
   return true;
}

//+------------------------------------------------------------------+
//| Formatar data/hora para string                                   |
//+------------------------------------------------------------------+
string CControlFlags::FormatDateTime(datetime dt)
{
   MqlDateTime mdt;
   TimeToStruct(dt, mdt);
   
   return StringFormat("%04d-%02d-%02d %02d:%02d:%02d",
                       mdt.year, mdt.mon, mdt.day,
                       mdt.hour, mdt.min, mdt.sec);
}
