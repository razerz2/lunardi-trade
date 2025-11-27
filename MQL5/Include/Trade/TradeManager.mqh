//+------------------------------------------------------------------+
//|                                               TradeManager.mqh   |
//|                         Gerenciamento de ordens e posições       |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Abrir trade SMC (wrapper que calcula lote e abre ordem)          |
//| symbol: símbolo do instrumento                                   |
//| orderType: ORDER_TYPE_BUY ou ORDER_TYPE_SELL                    |
//| entryPrice: preço de entrada                                     |
//| slPrice: preço do stop loss                                      |
//| tpPrice: preço do take profit                                    |
//| riskPercent: percentual de risco por trade                       |
//| Retorna: ticket da ordem aberta ou 0 se falhar                  |
//+------------------------------------------------------------------+
bool OpenSMCTrade(string symbol,
                  ENUM_ORDER_TYPE orderType,
                  double entryPrice,
                  double slPrice,
                  double tpPrice,
                  double riskPercent)
{
   // Verificar se já existe posição aberta no símbolo
   for(int i = 0; i < PositionsTotal(); i++)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0)
         continue;
      
      if(PositionGetString(POSITION_SYMBOL) == symbol)
      {
         Print("Já existe posição aberta no símbolo ", symbol);
         return false;
      }
   }
   
   // Calcular lote baseado em risco
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double riskAmount = balance * (riskPercent / 100.0);
   
   double slDistance = MathAbs(entryPrice - slPrice);
   if(slDistance <= 0)
   {
      Print("ERRO: Distância do SL inválida");
      return false;
   }
   
   double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
   double tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
   
   if(tickSize <= 0 || tickValue <= 0)
   {
      Print("ERRO: Dados do símbolo inválidos");
      return false;
   }
   
   // Calcular lote
   double lotSize = (riskAmount / slDistance) * (tickSize / tickValue);
   
   // Ajustar para o tipo de conta
   if(SymbolInfoInteger(symbol, SYMBOL_TRADE_CALC_MODE) == SYMBOL_CALC_MODE_FOREX)
   {
      double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
      int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
      if(digits == 3 || digits == 5)
         point *= 10;
      
      double tickValueLot = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE_PROFIT);
      if(tickValueLot > 0)
         lotSize = riskAmount / (slDistance / point * tickValueLot);
   }
   
   // Normalizar lote
   double minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
   
   lotSize = MathFloor(lotSize / lotStep) * lotStep;
   lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
   
   if(lotSize < minLot)
   {
      Print("ERRO: Lote calculado menor que mínimo permitido");
      return false;
   }
   
   // Preparar request
   MqlTradeRequest request;
   MqlTradeResult result;
   ZeroMemory(request);
   ZeroMemory(result);
   
   request.action = TRADE_ACTION_DEAL;
   request.symbol = symbol;
   request.volume = lotSize;
   request.type = orderType;
   request.price = (orderType == ORDER_TYPE_BUY) ? SymbolInfoDouble(symbol, SYMBOL_ASK) : SymbolInfoDouble(symbol, SYMBOL_BID);
   request.sl = slPrice;
   request.tp = tpPrice;
   request.deviation = 10;
   request.magic = 123456; // Magic number padrão
   request.comment = "lunardi-trade SMC";
   request.type_filling = ORDER_FILLING_FOK;
   
   // Tentar enviar ordem
   if(!OrderSend(request, result))
   {
      Print("ERRO ao abrir ordem: ", GetLastError(), " | ", result.comment);
      return false;
   }
   
   if(result.retcode != TRADE_RETCODE_DONE)
   {
      Print("ERRO ao abrir ordem. Retcode: ", result.retcode, " | ", result.comment);
      return false;
   }
   
   Print("Ordem SMC aberta com sucesso. Ticket: ", result.order, " | Lote: ", lotSize, " | Tipo: ", EnumToString(orderType));
   return true;
}

