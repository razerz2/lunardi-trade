//+------------------------------------------------------------------+
//|                                               Liquidity.mqh      |
//|                    Detecção de Liquidity Sweep (SMC)             |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Detectar Liquidity Sweep em um timeframe                         |
//| tf: timeframe para análise                                       |
//| lookback_bars: número de barras para procurar equal highs/lows  |
//| max_retest_bars: máximo de barras após o sweep para confirmar   |
//| sweep_level: nível onde ocorreu o sweep (saída)                 |
//| Retorna: true se sweep detectado                                 |
//+------------------------------------------------------------------+
bool DetectLiquiditySweep(ENUM_TIMEFRAMES tf,
                          int lookback_bars,
                          int max_retest_bars,
                          double &sweep_level)
{
   string symbol = _Symbol;
   sweep_level = 0.0;
   
   if(lookback_bars < 5 || max_retest_bars < 1)
      return false;
   
   // Procurar Equal Highs (para sweep de alta)
   double equalHighs[];
   int equalHighBars[];
   int equalHighCount = 0;
   
   ArrayResize(equalHighs, lookback_bars);
   ArrayResize(equalHighBars, lookback_bars);
   
   double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
   double tolerance = point * 5.0; // Tolerância de 5 pontos
   
   // Identificar topos que estão em níveis similares
   for(int i = 2; i < lookback_bars && i < Bars(symbol, tf) - 2; i++)
   {
      double high = iHigh(symbol, tf, i);
      
      // Verificar se é um topo local
      if(high > iHigh(symbol, tf, i + 1) && high > iHigh(symbol, tf, i - 1))
      {
         // Procurar outros topos similares
         bool foundMatch = false;
         for(int j = 0; j < equalHighCount; j++)
         {
            if(MathAbs(high - equalHighs[j]) <= tolerance)
            {
               // Já existe um topo neste nível
               foundMatch = true;
               break;
            }
         }
         
         if(!foundMatch)
         {
            // Procurar se há outro topo no mesmo nível
            for(int k = i + 1; k < lookback_bars && k < Bars(symbol, tf) - 2; k++)
            {
               double otherHigh = iHigh(symbol, tf, k);
               if(otherHigh > iHigh(symbol, tf, k + 1) && otherHigh > iHigh(symbol, tf, k - 1))
               {
                  if(MathAbs(high - otherHigh) <= tolerance)
                  {
                     // Encontrou um par de equal highs
                     equalHighs[equalHighCount] = (high + otherHigh) / 2.0;
                     equalHighBars[equalHighCount] = MathMin(i, k);
                     equalHighCount++;
                     break;
                  }
               }
            }
         }
      }
   }
   
   // Verificar sweep de alta (preço rompe acima e depois fecha abaixo)
   for(int i = 0; i < equalHighCount; i++)
   {
      double level = equalHighs[i];
      int baseBar = equalHighBars[i];
      
      // Verificar se houve rompimento acima nos próximos max_retest_bars
      for(int j = 1; j <= max_retest_bars && (baseBar - j) >= 0 && (baseBar - j) < Bars(symbol, tf) - 1; j++)
      {
         int checkBar = baseBar - j;
         double barHigh = iHigh(symbol, tf, checkBar);
         double barClose = iClose(symbol, tf, checkBar);
         
         // Se rompeu acima do nível
         if(barHigh > level + tolerance)
         {
            // Verificar se fechou abaixo
            if(barClose < level)
            {
               sweep_level = level;
               return true; // Sweep de alta detectado
            }
         }
      }
   }
   
   // Procurar Equal Lows (para sweep de baixa)
   double equalLows[];
   int equalLowBars[];
   int equalLowCount = 0;
   
   ArrayResize(equalLows, lookback_bars);
   ArrayResize(equalLowBars, lookback_bars);
   
   // Identificar fundos que estão em níveis similares
   for(int i = 2; i < lookback_bars && i < Bars(symbol, tf) - 2; i++)
   {
      double low = iLow(symbol, tf, i);
      
      // Verificar se é um fundo local
      if(low < iLow(symbol, tf, i + 1) && low < iLow(symbol, tf, i - 1))
      {
         // Procurar outros fundos similares
         bool foundMatch = false;
         for(int j = 0; j < equalLowCount; j++)
         {
            if(MathAbs(low - equalLows[j]) <= tolerance)
            {
               foundMatch = true;
               break;
            }
         }
         
         if(!foundMatch)
         {
            // Procurar se há outro fundo no mesmo nível
            for(int k = i + 1; k < lookback_bars && k < Bars(symbol, tf) - 2; k++)
            {
               double otherLow = iLow(symbol, tf, k);
               if(otherLow < iLow(symbol, tf, k + 1) && otherLow < iLow(symbol, tf, k - 1))
               {
                  if(MathAbs(low - otherLow) <= tolerance)
                  {
                     // Encontrou um par de equal lows
                     equalLows[equalLowCount] = (low + otherLow) / 2.0;
                     equalLowBars[equalLowCount] = MathMin(i, k);
                     equalLowCount++;
                     break;
                  }
               }
            }
         }
      }
   }
   
   // Verificar sweep de baixa (preço rompe abaixo e depois fecha acima)
   for(int i = 0; i < equalLowCount; i++)
   {
      double level = equalLows[i];
      int baseBar = equalLowBars[i];
      
      // Verificar se houve rompimento abaixo nos próximos max_retest_bars
      for(int j = 1; j <= max_retest_bars && (baseBar - j) >= 0 && (baseBar - j) < Bars(symbol, tf) - 1; j++)
      {
         int checkBar = baseBar - j;
         double barLow = iLow(symbol, tf, checkBar);
         double barClose = iClose(symbol, tf, checkBar);
         
         // Se rompeu abaixo do nível
         if(barLow < level - tolerance)
         {
            // Verificar se fechou acima
            if(barClose > level)
            {
               sweep_level = level;
               return true; // Sweep de baixa detectado
            }
         }
      }
   }
   
   return false; // Nenhum sweep detectado
}

