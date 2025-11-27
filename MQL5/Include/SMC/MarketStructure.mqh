//+------------------------------------------------------------------+
//|                                           MarketStructure.mqh    |
//|                    Análise de estrutura de mercado (SMC)         |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

#include "..\Context\HTFContext.mqh"

//+------------------------------------------------------------------+
//| Estruturas de dados (legado para compatibilidade)                |
//+------------------------------------------------------------------+
enum ENUM_POI_TYPE
{
   POI_SUPPLY,
   POI_DEMAND
};

enum ENUM_DIRECTION
{
   DIR_UP,
   DIR_DOWN
};

struct POI
{
   ENUM_POI_TYPE type;
   double price_high;
   double price_low;
   datetime time_start;
   datetime time_end;
   bool mitigated;
   int htf_bars_start;
   int htf_bars_end;
};

struct OrderBlock
{
   ENUM_DIRECTION direction;
   double price_high;
   double price_low;
   datetime time;
   int bar_index;
};

//+------------------------------------------------------------------+
//| Identificar tendência (BOS) no HTF                                |
//| Usa swings (zigzag simples ou HH/HL - LH/LL)                     |
//+------------------------------------------------------------------+
ENUM_TREND_DIRECTION GetHTFTrend(ENUM_TIMEFRAMES tf)
{
   string symbol = _Symbol;
   int barsToAnalyze = 50;
   
   if(Bars(symbol, tf) < 10)
      return TREND_UNKNOWN;
   
   // Coletar últimos swings (topos e fundos)
   double highs[];
   double lows[];
   int highBars[];
   int lowBars[];
   int highCount = 0;
   int lowCount = 0;
   
   ArrayResize(highs, barsToAnalyze);
   ArrayResize(lows, barsToAnalyze);
   ArrayResize(highBars, barsToAnalyze);
   ArrayResize(lowBars, barsToAnalyze);
   
   // Identificar topos e fundos locais
   for(int i = 2; i < barsToAnalyze && i < Bars(symbol, tf) - 2; i++)
   {
      double high = iHigh(symbol, tf, i);
      double low = iLow(symbol, tf, i);
      
      // Verificar se é topo local
      if(high > iHigh(symbol, tf, i + 1) && high > iHigh(symbol, tf, i - 1))
      {
         highs[highCount] = high;
         highBars[highCount] = i;
         highCount++;
      }
      
      // Verificar se é fundo local
      if(low < iLow(symbol, tf, i + 1) && low < iLow(symbol, tf, i - 1))
      {
         lows[lowCount] = low;
         lowBars[lowCount] = i;
         lowCount++;
      }
   }
   
   if(highCount < 2 || lowCount < 2)
      return TREND_UNKNOWN;
   
   // Últimos dois topos e dois fundos
   double lastHigh = highs[highCount - 1];
   double prevHigh = highs[highCount - 2];
   double lastLow = lows[lowCount - 1];
   double prevLow = lows[lowCount - 2];
   
   // Tendência de alta: HH (Higher High) e HL (Higher Low)
   if(lastHigh > prevHigh && lastLow > prevLow)
      return TREND_BULLISH;
   
   // Tendência de baixa: LH (Lower High) e LL (Lower Low)
   if(lastHigh < prevHigh && lastLow < prevLow)
      return TREND_BEARISH;
   
   return TREND_UNKNOWN;
}

//+------------------------------------------------------------------+
//| Buscar melhor POI (Supply/Demand) não mitigado na direção da tendência |
//+------------------------------------------------------------------+
bool FindHTFPOI(ENUM_TIMEFRAMES tf, ENUM_TREND_DIRECTION trend, POIZone &poi)
{
   string symbol = _Symbol;
   int barsLookback = 50;
   
   // Limpar estrutura
   poi.type = ZONE_DEMAND;
   poi.price_low = 0.0;
   poi.price_high = 0.0;
   poi.created_time = 0;
   poi.mitigated = true;
   
   if(Bars(symbol, tf) < 10)
      return false;
   
   double bestPOIHigh = 0.0;
   double bestPOILow = 0.0;
   datetime bestPOITime = 0;
   ENUM_ZONE_TYPE bestPOIType = ZONE_DEMAND;
   bool foundPOI = false;
   
   if(trend == TREND_BEARISH)
   {
      // Para tendência de venda: encontrar última Supply Zone não mitigada
      // Última vela de alta antes de um movimento forte de baixa (impulso)
      
      for(int i = 5; i < barsLookback && i < Bars(symbol, tf) - 5; i++)
      {
         double highAtI = iHigh(symbol, tf, i);
         double lowAtI = iLow(symbol, tf, i);
         double closeAtI = iClose(symbol, tf, i);
         double openAtI = iOpen(symbol, tf, i);
         
         // Verificar se é uma vela de alta (ou pelo menos não muito baixa)
         bool isBullishCandle = closeAtI > openAtI || (closeAtI == openAtI && closeAtI > (highAtI + lowAtI) / 2.0);
         
         if(!isBullishCandle)
            continue;
         
         // Verificar se há queda significativa após esta barra
         bool hasFallingMove = false;
         double lowestAfter = DBL_MAX;
         
         for(int j = i - 1; j >= 0 && j >= i - 15; j--)
         {
            double lowAfter = iLow(symbol, tf, j);
            if(lowAfter < lowAtI)
            {
               hasFallingMove = true;
               if(lowAfter < lowestAfter)
                  lowestAfter = lowAfter;
            }
         }
         
         if(hasFallingMove && (highAtI - lowestAfter) > (highAtI * 0.001)) // Queda de pelo menos 0.1%
         {
            // Expandir zona para incluir barras próximas
            double zoneHigh = highAtI;
            double zoneLow = lowAtI;
            
            for(int k = i + 1; k < i + 3 && k < Bars(symbol, tf); k++)
            {
               if(iHigh(symbol, tf, k) > zoneHigh)
                  zoneHigh = iHigh(symbol, tf, k);
               if(iLow(symbol, tf, k) < zoneLow)
                  zoneLow = iLow(symbol, tf, k);
            }
            
            // Verificar se já não foi mitigada
            bool isMitigated = false;
            for(int k = i - 1; k >= 0 && k >= i - 200; k--)
            {
               double closeAfter = iClose(symbol, tf, k);
               if(closeAfter >= zoneLow && closeAfter <= zoneHigh)
               {
                  double bodySize = MathAbs(closeAfter - iOpen(symbol, tf, k));
                  double zoneSize = zoneHigh - zoneLow;
                  if(bodySize > zoneSize * 0.3)
                  {
                     isMitigated = true;
                     break;
                  }
               }
            }
            
            if(!isMitigated && (!foundPOI || bestPOITime == 0 || iTime(symbol, tf, i) > bestPOITime))
            {
               bestPOIHigh = zoneHigh;
               bestPOILow = zoneLow;
               bestPOITime = iTime(symbol, tf, i);
               bestPOIType = ZONE_SUPPLY;
               foundPOI = true;
            }
         }
      }
   }
   else if(trend == TREND_BULLISH)
   {
      // Para tendência de compra: última Demand Zone não mitigada
      // Última vela de baixa antes de um forte movimento de alta
      
      for(int i = 5; i < barsLookback && i < Bars(symbol, tf) - 5; i++)
      {
         double highAtI = iHigh(symbol, tf, i);
         double lowAtI = iLow(symbol, tf, i);
         double closeAtI = iClose(symbol, tf, i);
         double openAtI = iOpen(symbol, tf, i);
         
         // Verificar se é uma vela de baixa (ou pelo menos não muito alta)
         bool isBearishCandle = closeAtI < openAtI || (closeAtI == openAtI && closeAtI < (highAtI + lowAtI) / 2.0);
         
         if(!isBearishCandle)
            continue;
         
         // Verificar se há alta significativa após esta barra
         bool hasRisingMove = false;
         double highestAfter = 0;
         
         for(int j = i - 1; j >= 0 && j >= i - 15; j--)
         {
            double highAfter = iHigh(symbol, tf, j);
            if(highAfter > highAtI)
            {
               hasRisingMove = true;
               if(highAfter > highestAfter)
                  highestAfter = highAfter;
            }
         }
         
         if(hasRisingMove && (highestAfter - lowAtI) > (lowAtI * 0.001)) // Alta de pelo menos 0.1%
         {
            // Expandir zona
            double zoneHigh = highAtI;
            double zoneLow = lowAtI;
            
            for(int k = i + 1; k < i + 3 && k < Bars(symbol, tf); k++)
            {
               if(iLow(symbol, tf, k) < zoneLow)
                  zoneLow = iLow(symbol, tf, k);
               if(iHigh(symbol, tf, k) > zoneHigh)
                  zoneHigh = iHigh(symbol, tf, k);
            }
            
            // Verificar se já não foi mitigada
            bool isMitigated = false;
            for(int k = i - 1; k >= 0 && k >= i - 200; k--)
            {
               double closeAfter = iClose(symbol, tf, k);
               if(closeAfter >= zoneLow && closeAfter <= zoneHigh)
               {
                  double bodySize = MathAbs(closeAfter - iOpen(symbol, tf, k));
                  double zoneSize = zoneHigh - zoneLow;
                  if(bodySize > zoneSize * 0.3)
                  {
                     isMitigated = true;
                     break;
                  }
               }
            }
            
            if(!isMitigated && (!foundPOI || bestPOITime == 0 || iTime(symbol, tf, i) > bestPOITime))
            {
               bestPOIHigh = zoneHigh;
               bestPOILow = zoneLow;
               bestPOITime = iTime(symbol, tf, i);
               bestPOIType = ZONE_DEMAND;
               foundPOI = true;
            }
         }
      }
   }
   
   if(foundPOI)
   {
      poi.type = bestPOIType;
      poi.price_high = bestPOIHigh;
      poi.price_low = bestPOILow;
      poi.created_time = bestPOITime;
      poi.mitigated = false;
      return true;
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Verificar se preço atual tocou o POI                             |
//+------------------------------------------------------------------+
bool IsPriceTouchingPOI(const POIZone &poi, double price, double tolerance_points)
{
   return (price >= poi.price_low - tolerance_points && price <= poi.price_high + tolerance_points);
}

//+------------------------------------------------------------------+
//| Detectar CHoCH no LTF                                             |
//| old_trend: tendência anterior (saída)                            |
//| new_trend: nova tendência após CHoCH (saída)                     |
//| swing_high: swing high rompido (saída)                           |
//| swing_low: swing low rompido (saída)                             |
//+------------------------------------------------------------------+
bool DetectCHoCH(ENUM_TIMEFRAMES tf, ENUM_TREND_DIRECTION &old_trend, ENUM_TREND_DIRECTION &new_trend,
                 double &swing_high, double &swing_low)
{
   string symbol = _Symbol;
   int barsToCheck = 30;
   
   old_trend = TREND_UNKNOWN;
   new_trend = TREND_UNKNOWN;
   swing_high = 0.0;
   swing_low = DBL_MAX;
   
   if(Bars(symbol, tf) < 10)
      return false;
   
   // Determinar "mini-tendência" anterior
   ENUM_TREND_DIRECTION miniTrend = GetHTFTrend(tf);
   
   // Coletar últimos swings significativos
   double lastHigh = 0.0;
   double lastLow = DBL_MAX;
   int lastHighBar = -1;
   int lastLowBar = -1;
   
   for(int i = 2; i < barsToCheck && i < Bars(symbol, tf) - 2; i++)
   {
      double high = iHigh(symbol, tf, i);
      double low = iLow(symbol, tf, i);
      
      // Verificar se é topo local
      if(high > iHigh(symbol, tf, i + 1) && high > iHigh(symbol, tf, i - 1))
      {
         if(high > lastHigh)
         {
            lastHigh = high;
            lastHighBar = i;
         }
      }
      
      // Verificar se é fundo local
      if(low < iLow(symbol, tf, i + 1) && low < iLow(symbol, tf, i - 1))
      {
         if(low < lastLow)
         {
            lastLow = low;
            lastLowBar = i;
         }
      }
   }
   
   if(lastHighBar < 0 || lastLowBar < 0)
      return false;
   
   double currentPrice = (SymbolInfoDouble(symbol, SYMBOL_BID) + SymbolInfoDouble(symbol, SYMBOL_ASK)) / 2.0;
   
   // CHoCH acontece quando:
   // - em tendência de alta, preço rompe um último LOW significativo
   // - em tendência de baixa, preço rompe o último HIGH significativo
   
   if(miniTrend == TREND_BULLISH || miniTrend == TREND_UNKNOWN)
   {
      // Tendência era de alta, verificar se rompeu fundo
      if(currentPrice < lastLow)
      {
         old_trend = TREND_BULLISH;
         new_trend = TREND_BEARISH;
         swing_high = lastHigh;
         swing_low = lastLow;
         return true;
      }
   }
   
   if(miniTrend == TREND_BEARISH || miniTrend == TREND_UNKNOWN)
   {
      // Tendência era de baixa, verificar se rompeu topo
      if(currentPrice > lastHigh)
      {
         old_trend = TREND_BEARISH;
         new_trend = TREND_BULLISH;
         swing_high = lastHigh;
         swing_low = lastLow;
         return true;
      }
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Criar OB (Order Block) a partir de um CHoCH no LTF               |
//| new_trend: nova tendência após CHoCH                             |
//| swing_high: swing high rompido                                   |
//| swing_low: swing low rompido                                     |
//| ob_zone: zona de Order Block criada (saída)                      |
//+------------------------------------------------------------------+
bool BuildOBFromCHoCH(ENUM_TIMEFRAMES tf, ENUM_TREND_DIRECTION new_trend,
                      double swing_high, double swing_low,
                      POIZone &ob_zone)
{
   string symbol = _Symbol;
   int barsToCheck = 20;
   
   // Limpar estrutura
   ob_zone.type = ZONE_DEMAND;
   ob_zone.price_low = 0.0;
   ob_zone.price_high = 0.0;
   ob_zone.created_time = 0;
   ob_zone.mitigated = false;
   
   if(Bars(symbol, tf) < 5)
      return false;
   
   if(new_trend == TREND_BEARISH)
   {
      // Para venda (nova tendência de baixa):
      // OB = última vela de alta antes da perna forte de baixa (que causou o rompimento)
      
      // Procurar a última vela de alta antes do rompimento do swing_low
      for(int i = 1; i < barsToCheck && i < Bars(symbol, tf) - 1; i++)
      {
         double low = iLow(symbol, tf, i);
         
         // Encontrar onde ocorreu o rompimento
         if(low <= swing_low)
         {
            // Vela que causou o rompimento
            int breakBar = i;
            
            // Procurar última vela de alta antes do rompimento
            for(int j = breakBar + 1; j < breakBar + 5 && j < Bars(symbol, tf) - 1; j++)
            {
               double close = iClose(symbol, tf, j);
               double open = iOpen(symbol, tf, j);
               
               if(close > open) // Vela de alta
               {
                  ob_zone.type = ZONE_SUPPLY;
                  ob_zone.price_high = iHigh(symbol, tf, j);
                  ob_zone.price_low = iLow(symbol, tf, j);
                  ob_zone.created_time = iTime(symbol, tf, j);
                  return true;
               }
            }
            
            // Se não encontrou vela de alta específica, usar a última vela antes do rompimento
            if(breakBar + 1 < Bars(symbol, tf))
            {
               int obBar = breakBar + 1;
               ob_zone.type = ZONE_SUPPLY;
               ob_zone.price_high = iHigh(symbol, tf, obBar);
               ob_zone.price_low = iLow(symbol, tf, obBar);
               ob_zone.created_time = iTime(symbol, tf, obBar);
               return true;
            }
         }
      }
   }
   else if(new_trend == TREND_BULLISH)
   {
      // Para compra (nova tendência de alta):
      // OB = última vela de baixa antes da perna forte de alta
      
      // Procurar a última vela de baixa antes do rompimento do swing_high
      for(int i = 1; i < barsToCheck && i < Bars(symbol, tf) - 1; i++)
      {
         double high = iHigh(symbol, tf, i);
         
         // Encontrar onde ocorreu o rompimento
         if(high >= swing_high)
         {
            // Vela que causou o rompimento
            int breakBar = i;
            
            // Procurar última vela de baixa antes do rompimento
            for(int j = breakBar + 1; j < breakBar + 5 && j < Bars(symbol, tf) - 1; j++)
            {
               double close = iClose(symbol, tf, j);
               double open = iOpen(symbol, tf, j);
               
               if(close < open) // Vela de baixa
               {
                  ob_zone.type = ZONE_DEMAND;
                  ob_zone.price_high = iHigh(symbol, tf, j);
                  ob_zone.price_low = iLow(symbol, tf, j);
                  ob_zone.created_time = iTime(symbol, tf, j);
                  return true;
               }
            }
            
            // Se não encontrou vela de baixa específica, usar a última vela antes do rompimento
            if(breakBar + 1 < Bars(symbol, tf))
            {
               int obBar = breakBar + 1;
               ob_zone.type = ZONE_DEMAND;
               ob_zone.price_high = iHigh(symbol, tf, obBar);
               ob_zone.price_low = iLow(symbol, tf, obBar);
               ob_zone.created_time = iTime(symbol, tf, obBar);
               return true;
            }
         }
      }
   }
   
   return false;
}

