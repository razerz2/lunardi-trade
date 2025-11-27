//+------------------------------------------------------------------+
//|                                             SQLiteWrapper.mqh    |
//|                    Wrapper para SQLite3 DLL no MQL5              |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Importar funções da DLL SQLite3                                  |
//+------------------------------------------------------------------+
#import "sqlite3.dll"
   // Abrir conexão com banco
   int sqlite3_open(string filename, int &db);
   
   // Fechar conexão
   int sqlite3_close(int db);
   
   // Executar SQL simples
   int sqlite3_exec(int db, string sql, int callback, int arg, string &errmsg);
   
   // Preparar statement
   int sqlite3_prepare_v2(int db, string sql, int length, int &stmt, int &tail);
   
   // Bind parâmetros (strings)
   int sqlite3_bind_text(int stmt, int index, string value, int length, int destructor);
   
   // Bind parâmetros (doubles)
   int sqlite3_bind_double(int stmt, int index, double value);
   
   // Bind parâmetros (integers)
   int sqlite3_bind_int64(int stmt, int index, long value);
   
   // Bind NULL
   int sqlite3_bind_null(int stmt, int index);
   
   // Executar statement
   int sqlite3_step(int stmt);
   
   // Obter coluna (text)
   string sqlite3_column_text(int stmt, int col);
   
   // Obter coluna (double)
   double sqlite3_column_double(int stmt, int col);
   
   // Obter coluna (int64)
   long sqlite3_column_int64(int stmt, int col);
   
   // Reset statement
   int sqlite3_reset(int stmt);
   
   // Finalizar statement
   int sqlite3_finalize(int stmt);
   
   // Obter número de colunas
   int sqlite3_column_count(int stmt);
   
   // Obter nome da coluna
   string sqlite3_column_name(int stmt, int col);
   
   // Obter último erro
   string sqlite3_errmsg(int db);
   
   // Última linha inserida
   long sqlite3_last_insert_rowid(int db);
#import

//+------------------------------------------------------------------+
//| Códigos de retorno SQLite                                        |
//+------------------------------------------------------------------+
#define SQLITE_OK           0
#define SQLITE_ERROR        1
#define SQLITE_BUSY         5
#define SQLITE_LOCKED       6
#define SQLITE_NOMEM        7
#define SQLITE_READONLY     8
#define SQLITE_INTERRUPT    9
#define SQLITE_IOERR        10
#define SQLITE_CORRUPT      11
#define SQLITE_NOTFOUND     12
#define SQLITE_FULL         13
#define SQLITE_CANTOPEN     14
#define SQLITE_PROTOCOL     15
#define SQLITE_EMPTY        16
#define SQLITE_SCHEMA       17
#define SQLITE_TOOBIG       18
#define SQLITE_CONSTRAINT   19
#define SQLITE_MISMATCH     20
#define SQLITE_MISUSE       21
#define SQLITE_NOLFS        22
#define SQLITE_AUTH         23
#define SQLITE_FORMAT       24
#define SQLITE_RANGE        25
#define SQLITE_NOTADB       26
#define SQLITE_NOTICE       27
#define SQLITE_WARNING      28
#define SQLITE_ROW          100
#define SQLITE_DONE         101

//+------------------------------------------------------------------+
//| Classe wrapper para SQLite                                       |
//+------------------------------------------------------------------+
class CSQLiteWrapper
{
private:
   int m_db;
   bool m_isOpen;
   string m_dbPath;
   
public:
   CSQLiteWrapper();
   ~CSQLiteWrapper();
   
   bool Open(string dbPath);
   void Close();
   bool IsOpen() { return m_isOpen; }
   
   bool ExecuteSQL(string sql, string &errorMsg);
   bool Prepare(string sql, int &stmt);
   bool Step(int stmt);
   void Finalize(int stmt);
   void Reset(int stmt);
   
   // Bind helpers
   bool BindText(int stmt, int index, string value);
   bool BindDouble(int stmt, int index, double value);
   bool BindInt64(int stmt, int index, long value);
   bool BindNull(int stmt, int index);
   
   // Column getters
   string GetColumnText(int stmt, int col);
   double GetColumnDouble(int stmt, int col);
   long GetColumnInt64(int stmt, int col);
   int GetColumnCount(int stmt);
   string GetColumnName(int stmt, int col);
   
   long GetLastInsertRowID();
   string GetLastError();
   string EscapeString(string str);
};

//+------------------------------------------------------------------+
//| Construtor                                                       |
//+------------------------------------------------------------------+
CSQLiteWrapper::CSQLiteWrapper()
{
   m_db = 0;
   m_isOpen = false;
   m_dbPath = "";
}

//+------------------------------------------------------------------+
//| Destrutor - fecha conexão se aberta                             |
//+------------------------------------------------------------------+
CSQLiteWrapper::~CSQLiteWrapper()
{
   Close();
}

//+------------------------------------------------------------------+
//| Abrir banco de dados                                            |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::Open(string dbPath)
{
   if(m_isOpen)
      Close();
   
   m_dbPath = dbPath;
   int result = sqlite3_open(dbPath, m_db);
   
   if(result != SQLITE_OK)
   {
      string errMsg = GetLastError();
      Print("ERRO ao abrir banco SQLite: ", errMsg, " | Código: ", result);
      m_isOpen = false;
      return false;
   }
   
   m_isOpen = true;
   return true;
}

//+------------------------------------------------------------------+
//| Fechar banco de dados                                           |
//+------------------------------------------------------------------+
void CSQLiteWrapper::Close()
{
   if(m_isOpen && m_db > 0)
   {
      sqlite3_close(m_db);
      m_db = 0;
      m_isOpen = false;
   }
}

//+------------------------------------------------------------------+
//| Executar SQL simples                                             |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::ExecuteSQL(string sql, string &errorMsg)
{
   if(!m_isOpen)
   {
      errorMsg = "Banco não está aberto";
      return false;
   }
   
   string errmsg = "";
   int result = sqlite3_exec(m_db, sql, 0, 0, errmsg);
   
   if(result != SQLITE_OK)
   {
      errorMsg = errmsg;
      if(StringLen(errmsg) == 0)
         errorMsg = GetLastError();
      return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| Preparar statement                                               |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::Prepare(string sql, int &stmt)
{
   if(!m_isOpen)
      return false;
   
   int tail = 0;
   int result = sqlite3_prepare_v2(m_db, sql, -1, stmt, tail);
   
   return (result == SQLITE_OK && stmt > 0);
}

//+------------------------------------------------------------------+
//| Executar step no statement                                       |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::Step(int stmt)
{
   int result = sqlite3_step(stmt);
   return (result == SQLITE_ROW || result == SQLITE_DONE);
}

//+------------------------------------------------------------------+
//| Finalizar statement                                              |
//+------------------------------------------------------------------+
void CSQLiteWrapper::Finalize(int stmt)
{
   if(stmt > 0)
      sqlite3_finalize(stmt);
}

//+------------------------------------------------------------------+
//| Reset statement                                                  |
//+------------------------------------------------------------------+
void CSQLiteWrapper::Reset(int stmt)
{
   if(stmt > 0)
      sqlite3_reset(stmt);
}

//+------------------------------------------------------------------+
//| Bind text                                                        |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::BindText(int stmt, int index, string value)
{
   return (sqlite3_bind_text(stmt, index, value, -1, 0) == SQLITE_OK);
}

//+------------------------------------------------------------------+
//| Bind double                                                      |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::BindDouble(int stmt, int index, double value)
{
   return (sqlite3_bind_double(stmt, index, value) == SQLITE_OK);
}

//+------------------------------------------------------------------+
//| Bind int64                                                       |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::BindInt64(int stmt, int index, long value)
{
   return (sqlite3_bind_int64(stmt, index, value) == SQLITE_OK);
}

//+------------------------------------------------------------------+
//| Bind null                                                        |
//+------------------------------------------------------------------+
bool CSQLiteWrapper::BindNull(int stmt, int index)
{
   return (sqlite3_bind_null(stmt, index) == SQLITE_OK);
}

//+------------------------------------------------------------------+
//| Obter coluna texto                                               |
//+------------------------------------------------------------------+
string CSQLiteWrapper::GetColumnText(int stmt, int col)
{
   return sqlite3_column_text(stmt, col);
}

//+------------------------------------------------------------------+
//| Obter coluna double                                              |
//+------------------------------------------------------------------+
double CSQLiteWrapper::GetColumnDouble(int stmt, int col)
{
   return sqlite3_column_double(stmt, col);
}

//+------------------------------------------------------------------+
//| Obter coluna int64                                               |
//+------------------------------------------------------------------+
long CSQLiteWrapper::GetColumnInt64(int stmt, int col)
{
   return sqlite3_column_int64(stmt, col);
}

//+------------------------------------------------------------------+
//| Obter número de colunas                                          |
//+------------------------------------------------------------------+
int CSQLiteWrapper::GetColumnCount(int stmt)
{
   return sqlite3_column_count(stmt);
}

//+------------------------------------------------------------------+
//| Obter nome da coluna                                             |
//+------------------------------------------------------------------+
string CSQLiteWrapper::GetColumnName(int stmt, int col)
{
   return sqlite3_column_name(stmt, col);
}

//+------------------------------------------------------------------+
//| Obter último rowid inserido                                      |
//+------------------------------------------------------------------+
long CSQLiteWrapper::GetLastInsertRowID()
{
   if(!m_isOpen)
      return 0;
   
   return sqlite3_last_insert_rowid(m_db);
}

//+------------------------------------------------------------------+
//| Obter último erro                                                |
//+------------------------------------------------------------------+
string CSQLiteWrapper::GetLastError()
{
   if(!m_isOpen)
      return "Banco não está aberto";
   
   return sqlite3_errmsg(m_db);
}

//+------------------------------------------------------------------+
//| Escapar string para SQL                                          |
//+------------------------------------------------------------------+
string CSQLiteWrapper::EscapeString(string str)
{
   // Escapar aspas simples duplicando-as
   StringReplace(str, "'", "''");
   return str;
}

