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
   
   // Configurar busy timeout (aguardar antes de retornar erro de bloqueio)
   int sqlite3_busy_timeout(int db, int ms);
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
   Print("[SQLite] Tentando abrir banco de dados...");
   Print("[SQLite] Caminho: ", dbPath);
   
   // Validar caminho
   if(StringLen(dbPath) == 0)
   {
      Print("[SQLite] ERRO: Caminho do banco está vazio!");
      return false;
   }
   
   // Verificar se o diretório existe (extrair diretório do caminho)
   string dirPath = dbPath;
   int lastSlash = StringFind(dirPath, "\\", StringLen(dirPath) - 1);
   if(lastSlash < 0)
      lastSlash = StringFind(dirPath, "/", StringLen(dirPath) - 1);
   
   if(lastSlash >= 0)
   {
      dirPath = StringSubstr(dirPath, 0, lastSlash + 1);
      Print("[SQLite] Diretório: ", dirPath);
      
      // Tentar criar diretório se não existir (usando FileOpen para verificar)
      int fileHandle = FileOpen(dirPath + "test.tmp", FILE_WRITE|FILE_TXT);
      if(fileHandle == INVALID_HANDLE)
      {
         Print("[SQLite] AVISO: Não foi possível verificar/criar diretório. Continuando...");
      }
      else
      {
         FileClose(fileHandle);
         FileDelete(dirPath + "test.tmp");
      }
   }
   
   // Fechar conexão anterior se existir
   if(m_isOpen)
   {
      Print("[SQLite] Fechando conexão anterior...");
      Close();
   }
   
   // Resetar handle do banco
   m_db = 0;
   m_dbPath = dbPath;
   
   // Verificar se o arquivo do banco já existe (criado pelo Laravel)
   // Tentar abrir em modo leitura para verificar existência
   Print("[SQLite] Verificando se arquivo existe...");
   int fileHandle = FileOpen(dbPath, FILE_READ|FILE_BIN);
   bool dbExists = (fileHandle != INVALID_HANDLE);
   
   if(dbExists)
   {
      FileClose(fileHandle);
      long fileSize = FileSize(dbPath);
      Print("[SQLite] ✓ Banco de dados já existe (criado pelo Laravel)");
      Print("[SQLite] Tamanho: ", fileSize, " bytes");
   }
   else
   {
      Print("[SQLite] Banco de dados não existe ou não foi possível acessar via FileOpen");
      Print("[SQLite] Tentando verificar diretório...");
      
      // Extrair diretório
      string dirPath = dbPath;
      int lastSlash = StringFind(dirPath, "\\", StringLen(dirPath) - 1);
      if(lastSlash < 0)
         lastSlash = StringFind(dirPath, "/", StringLen(dirPath) - 1);
      
      if(lastSlash >= 0)
      {
         dirPath = StringSubstr(dirPath, 0, lastSlash + 1);
         Print("[SQLite] Diretório: ", dirPath);
         
         // Tentar criar arquivo de teste no diretório
         string testFile = dirPath + "sqlite_test.tmp";
         int testHandle = FileOpen(testFile, FILE_WRITE|FILE_TXT);
         if(testHandle != INVALID_HANDLE)
         {
            FileWriteString(testHandle, "test");
            FileClose(testHandle);
            FileDelete(testFile);
            Print("[SQLite] ✓ Diretório é acessível e tem permissões de escrita");
         }
         else
         {
            Print("[SQLite] ERRO: Não foi possível criar arquivo de teste no diretório");
            Print("[SQLite] Verifique permissões do diretório: ", dirPath);
         }
      }
      
      Print("[SQLite] O SQLite tentará criar o arquivo automaticamente");
   }
   
   // Normalizar caminho para Windows (barras duplas)
   string normalizedPath = dbPath;
   StringReplace(normalizedPath, "/", "\\");
   if(normalizedPath != dbPath)
   {
      Print("[SQLite] Caminho normalizado (barras duplas): ", normalizedPath);
      dbPath = normalizedPath;
   }
   
   // Tentar abrir banco
   Print("[SQLite] Chamando sqlite3_open...");
   Print("[SQLite] Caminho final: ", dbPath);
   Print("[SQLite] Tamanho do caminho: ", StringLen(dbPath), " caracteres");
   
   // Tentar abrir com flags de criação se não existir
   // SQLite3_open cria o arquivo automaticamente se não existir
   int dbHandle = 0;
   Print("[SQLite] Tentando abrir com caminho: ", dbPath);
   int result = sqlite3_open(dbPath, dbHandle);
   
   Print("[SQLite] Resultado sqlite3_open: ", result, " | Handle: ", dbHandle);
   
   // IMPORTANTE: Se result != SQLITE_OK, tratar erro adequadamente
   if(result != SQLITE_OK)
   {
      string errMsg = "Código de erro: " + IntegerToString(result);
      
      // Para SQLITE_CANTOPEN, o handle pode ser inválido e não deve ser fechado
      // Tentar fechar apenas se o handle parecer válido E o erro não for CANTOPEN
      if(dbHandle > 0 && result != SQLITE_CANTOPEN)
      {
         // Tentar fechar handle apenas se não for CANTOPEN
         // CANTOPEN geralmente retorna handle inválido que causa crash ao fechar
         Print("[SQLite] Tentando fechar handle após erro...");
         sqlite3_close(dbHandle);
         dbHandle = 0;
      }
      else if(result == SQLITE_CANTOPEN)
      {
         Print("[SQLite] AVISO: Erro CANTOPEN - não tentando fechar handle (pode ser inválido)");
         // Não fechar handle em caso de CANTOPEN para evitar crash
         dbHandle = 0;
      }
      
      // Mensagens de erro específicas
      string errorDesc = "";
      if(result == SQLITE_CANTOPEN)
         errorDesc = " (CANTOPEN - Não foi possível abrir o arquivo)";
      else if(result == SQLITE_ERROR)
         errorDesc = " (ERROR - Erro geral)";
      else if(result == SQLITE_NOMEM)
         errorDesc = " (NOMEM - Sem memória)";
      
      Print("[SQLite] ========================================");
      Print("[SQLite] ERRO ao abrir banco SQLite");
      Print("[SQLite] ========================================");
      Print("[SQLite] Código: ", result, errorDesc);
      Print("[SQLite] Mensagem: ", errMsg);
      Print("[SQLite] Caminho: ", dbPath);
      
      // Verificar se o arquivo existe
      int checkFile = FileOpen(dbPath, FILE_READ|FILE_BIN);
      bool fileExists = (checkFile != INVALID_HANDLE);
      if(checkFile != INVALID_HANDLE)
         FileClose(checkFile);
      
      Print("[SQLite] Arquivo existe: ", (fileExists ? "SIM" : "NÃO"));
      
      if(result == SQLITE_CANTOPEN)
      {
         Print("[SQLite] ========================================");
         Print("[SQLite] Possíveis causas do erro CANTOPEN:");
         Print("[SQLite]   1. Arquivo está bloqueado (Laravel pode estar usando)");
         Print("[SQLite]   2. Sem permissões de leitura/escrita");
         Print("[SQLite]   3. Diretório não existe");
         Print("[SQLite]   4. Caminho incorreto");
         Print("[SQLite] ========================================");
         Print("[SQLite] Soluções:");
         Print("[SQLite]   1. Verifique se o Laravel não está rodando");
         Print("[SQLite]   2. Verifique permissões do arquivo/diretório");
         Print("[SQLite]   3. Tente usar caminho com barras simples: C:/lunardi-trade/lunardi_trade.sqlite");
         Print("[SQLite]   4. Ou barras duplas: C:\\\\lunardi-trade\\\\lunardi_trade.sqlite");
      }
      else
      {
         Print("[SQLite] ========================================");
         Print("[SQLite] Verifique:");
         Print("  1. Se o diretório existe: ", dirPath);
         Print("  2. Se há permissões de escrita no diretório");
         Print("  3. Se o caminho está correto");
         Print("  4. Se a DLL sqlite3.dll está na pasta Libraries");
         Print("  5. Se 'Allow DLL imports' está habilitado");
      }
      Print("[SQLite] ========================================");
      
      m_isOpen = false;
      m_db = 0;
      return false;
   }
   
   // Verificar se handle é válido
   if(dbHandle <= 0)
   {
      Print("[SQLite] ERRO: Handle do banco inválido após sqlite3_open (resultado OK mas handle = 0)");
      m_isOpen = false;
      m_db = 0;
      return false;
   }
   
   m_db = dbHandle;
   m_isOpen = true;
   Print("[SQLite] ✓ Banco de dados aberto com sucesso");
   Print("[SQLite] Handle: ", dbHandle);
   
   // Configurar para acesso concorrente (Laravel + EA ao mesmo tempo)
   Print("[SQLite] Configurando para acesso concorrente...");
   
   // 1. Configurar busy timeout (aguardar até 5 segundos se arquivo estiver bloqueado)
   int timeoutResult = sqlite3_busy_timeout(dbHandle, 5000);
   if(timeoutResult == SQLITE_OK)
   {
      Print("[SQLite] ✓ Busy timeout configurado: 5000ms");
   }
   else
   {
      Print("[SQLite] AVISO: Falha ao configurar busy timeout (código: ", timeoutResult, ")");
   }
   
   // 2. Configurar WAL mode (Write-Ahead Logging) - melhora acesso concorrente
   string errorMsg = "";
   string walSQL = "PRAGMA journal_mode=WAL;";
   if(ExecuteSQL(walSQL, errorMsg))
   {
      Print("[SQLite] ✓ WAL mode configurado (melhora acesso concorrente)");
   }
   else
   {
      Print("[SQLite] AVISO: Falha ao configurar WAL mode: ", errorMsg);
      Print("[SQLite] Continuando sem WAL mode...");
   }
   
   // 3. Configurar synchronous para melhor performance com WAL
   string syncSQL = "PRAGMA synchronous=NORMAL;";
   if(ExecuteSQL(syncSQL, errorMsg))
   {
      Print("[SQLite] ✓ Synchronous configurado para NORMAL");
   }
   
   Print("[SQLite] Configuração de acesso concorrente concluída");
   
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

