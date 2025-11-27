//+------------------------------------------------------------------+
//|                                               TradeManager.mqh   |
//|                         Gerenciamento de ordens e posições       |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Classe para gerenciar trades                                     |
//+------------------------------------------------------------------+
class CTradeManager
{
private:
   ulong m_magicNumber;
   double m_riskPerTrade;
   int m_slPipsMin;
   int m_slPipsMax;
   double m_riskRewardRatio;
   double m_lastLotSize;
   
public:
   CTradeManager();
   ~CTradeManager();
   
   void Initialize(ulong magic, double riskPercent, int slMin, int slMax, double rr);
   ulong OpenBuy(double entry, double sl, double tp);
   ulong OpenSell(double entry, double sl, double tp);
   void ManageOpenPositions();
   int CountPositions();
   double GetLastLotSize() { return m_lastLotSize; }
   
private:
   double CalculateLotSize(double entry, double sl);
   double GetPoint();
   int GetPipsFromPrice(double price1, double price2);
   bool MoveToBreakeven(ulong ticket);
};

//+------------------------------------------------------------------+
//| Construtor                                                       |
//+------------------------------------------------------------------+
CTradeManager::CTradeManager()
{
   m_magicNumber = 0;
   m_riskPerTrade = 1.0;
   m_slPipsMin = 10;
   m_slPipsMax = 50;
   m_riskRewardRatio = 2.0;
   m_lastLotSize = 0;
}

//+------------------------------------------------------------------+
//| Destrutor                                                        |
//+------------------------------------------------------------------+
CTradeManager::~CTradeManager()
{
}

//+------------------------------------------------------------------+
//| Inicializar parâmetros                                           |
//+------------------------------------------------------------------+
void CTradeManager::Initialize(ulong magic, double riskPercent, int slMin, int slMax, double rr)
{
   m_magicNumber = magic;
   m_riskPerTrade = riskPercent;
   m_slPipsMin = slMin;
   m_slPipsMax = slMax;
   m_riskRewardRatio = rr;
}

//+------------------------------------------------------------------+
//| Abrir ordem de compra                                            |
//+------------------------------------------------------------------+
ulong CTradeManager::OpenBuy(double entry, double sl, double tp)
{
   MqlTradeRequest request;
   MqlTradeResult result;
   ZeroMemory(request);
   ZeroMemory(result);
   
   // Calcular lote
   double lotSize = CalculateLotSize(entry, sl);
   if(lotSize <= 0)
   {
      Print("ERRO: Tamanho de lote inválido: ", lotSize);
      return 0;
   }
   
   // Normalizar lote
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   
   lotSize = MathFloor(lotSize / lotStep) * lotStep;
   lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
   
   // Preparar request
   request.action = TRADE_ACTION_DEAL;
   request.symbol = _Symbol;
   request.volume = lotSize;
   request.type = ORDER_TYPE_BUY;
   request.price = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   request.sl = sl;
   request.tp = tp;
   request.deviation = 10;
   request.magic = m_magicNumber;
   request.comment = "lunardi-trade EA";
   request.type_filling = ORDER_FILLING_FOK;
   
   // Tentar enviar ordem
   if(!OrderSend(request, result))
   {
      Print("ERRO ao abrir BUY: ", GetLastError(), " | ", result.comment);
      return 0;
   }
   
   if(result.retcode != TRADE_RETCODE_DONE)
   {
      Print("ERRO ao abrir BUY. Retcode: ", result.retcode, " | ", result.comment);
      return 0;
   }
   
   m_lastLotSize = lotSize;
   Print("BUY aberto com sucesso. Ticket: ", result.order, " | Lote: ", lotSize);
   
   return result.order;
}

//+------------------------------------------------------------------+
//| Abrir ordem de venda                                             |
//+------------------------------------------------------------------+
ulong CTradeManager::OpenSell(double entry, double sl, double tp)
{
   MqlTradeRequest request;
   MqlTradeResult result;
   ZeroMemory(request);
   ZeroMemory(result);
   
   // Calcular lote
   double lotSize = CalculateLotSize(entry, sl);
   if(lotSize <= 0)
   {
      Print("ERRO: Tamanho de lote inválido: ", lotSize);
      return 0;
   }
   
   // Normalizar lote
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   
   lotSize = MathFloor(lotSize / lotStep) * lotStep;
   lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
   
   // Preparar request
   request.action = TRADE_ACTION_DEAL;
   request.symbol = _Symbol;
   request.volume = lotSize;
   request.type = ORDER_TYPE_SELL;
   request.price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   request.sl = sl;
   request.tp = tp;
   request.deviation = 10;
   request.magic = m_magicNumber;
   request.comment = "lunardi-trade EA";
   request.type_filling = ORDER_FILLING_FOK;
   
   // Tentar enviar ordem
   if(!OrderSend(request, result))
   {
      Print("ERRO ao abrir SELL: ", GetLastError(), " | ", result.comment);
      return 0;
   }
   
   if(result.retcode != TRADE_RETCODE_DONE)
   {
      Print("ERRO ao abrir SELL. Retcode: ", result.retcode, " | ", result.comment);
      return 0;
   }
   
   m_lastLotSize = lotSize;
   Print("SELL aberto com sucesso. Ticket: ", result.order, " | Lote: ", lotSize);
   
   return result.order;
}

//+------------------------------------------------------------------+
//| Gerenciar posições abertas                                       |
//+------------------------------------------------------------------+
void CTradeManager::ManageOpenPositions()
{
   // Verificar todas as posições abertas com este magic number
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0)
         continue;
      
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      
      if(PositionGetInteger(POSITION_MAGIC) != m_magicNumber)
         continue;
      
      // Opcional: mover para breakeven após certo lucro
      // MoveToBreakeven(ticket);
   }
}

//+------------------------------------------------------------------+
//| Contar posições abertas                                          |
//+------------------------------------------------------------------+
int CTradeManager::CountPositions()
{
   int count = 0;
   
   for(int i = 0; i < PositionsTotal(); i++)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0)
         continue;
      
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      
      if(PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
         count++;
   }
   
   return count;
}

//+------------------------------------------------------------------+
//| Calcular tamanho do lote baseado no risco                        |
//+------------------------------------------------------------------+
double CTradeManager::CalculateLotSize(double entry, double sl)
{
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double riskAmount = balance * (m_riskPerTrade / 100.0);
   
   double slDistance = MathAbs(entry - sl);
   if(slDistance <= 0)
   {
      Print("ERRO: Distância do SL inválida");
      return 0;
   }
   
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   
   if(tickSize <= 0 || tickValue <= 0)
   {
      Print("ERRO: Dados do símbolo inválidos");
      return 0;
   }
   
   // Calcular lote
   double lotSize = (riskAmount / slDistance) * (tickSize / tickValue);
   
   // Ajustar para o tipo de conta
   if(SymbolInfoInteger(_Symbol, SYMBOL_TRADE_CALC_MODE) == SYMBOL_CALC_MODE_FOREX)
   {
      // Para Forex, usar cálculo simplificado
      double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      if(_Digits == 3 || _Digits == 5)
         point *= 10;
      
      lotSize = riskAmount / (slDistance / point * SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE));
   }
   
   return lotSize;
}

//+------------------------------------------------------------------+
//| Obter valor de um ponto                                          |
//+------------------------------------------------------------------+
double CTradeManager::GetPoint()
{
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   
   // Ajustar para contas de 5 dígitos
   if(_Digits == 3 || _Digits == 5)
      point *= 10;
   
   return point;
}

//+------------------------------------------------------------------+
//| Obter pips a partir de dois preços                               |
//+------------------------------------------------------------------+
int CTradeManager::GetPipsFromPrice(double price1, double price2)
{
   double point = GetPoint();
   return (int)MathRound(MathAbs(price1 - price2) / point);
}

//+------------------------------------------------------------------+
//| Mover posição para breakeven (opcional)                          |
//+------------------------------------------------------------------+
bool CTradeManager::MoveToBreakeven(ulong ticket)
{
   if(!PositionSelectByTicket(ticket))
      return false;
   
   double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
   double currentSL = PositionGetDouble(POSITION_SL);
   double currentTP = PositionGetDouble(POSITION_TP);
   ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
   
   // Verificar se já está em breakeven
   double point = GetPoint();
   if(type == POSITION_TYPE_BUY)
   {
      if(MathAbs(currentSL - openPrice) < point)
         return true; // Já está em breakeven
   }
   else
   {
      if(MathAbs(currentSL - openPrice) < point)
         return true;
   }
   
   // Verificar lucro atual
   double profit = PositionGetDouble(POSITION_PROFIT);
   double swap = PositionGetDouble(POSITION_SWAP);
   double totalProfit = profit + swap;
   
   // Mover para breakeven se lucro for pelo menos 1x o risco inicial
   // (implementação simplificada - pode ser ajustada)
   
   return false; // Não mover por enquanto
}

