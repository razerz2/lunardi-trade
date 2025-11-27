//+------------------------------------------------------------------+
//|                                             VolumeAnalysis.mqh   |
//|                    Análise de volume para confirmação            |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Direção de volume                                                |
//+------------------------------------------------------------------+
enum ENUM_VOLUME_DIRECTION
  {
   VOL_FOR_SELL,
   VOL_FOR_BUY
  };

//+------------------------------------------------------------------+
//| Divergência de volume simples entre últimos swings               |
//| tf: timeframe para análise                                       |
//| direction: VOL_FOR_SELL para venda, VOL_FOR_BUY para compra     |
//| lookback_bars: número de barras para procurar swings             |
//| min_ratio: razão mínima para considerar divergência (ex: 0.85)  |
//| Retorna: true se houver divergência                              |
//+------------------------------------------------------------------+
bool CheckVolumeDivergence(ENUM_TIMEFRAMES tf,
                           ENUM_VOLUME_DIRECTION direction,
                           int lookback_bars,
                           double min_ratio)
{
   string symbol = _Symbol;
   
   if(lookback_bars < 5)
      return false;
   
   if(direction == VOL_FOR_SELL)
   {
      // Para venda (VOL_FOR_SELL):
      // Encontrar dois últimos topos de preço dentro de lookback_bars
      // Último topo de preço é mais alto que o anterior
      // Pegar o volume (iVolume) nos candles desses topos
      // Se volume_ultimo <= volume_anterior * min_ratio → divergência de fraqueza compradora
      
      double priceHighs[];
      long volumes[];
      int topBars[];
      int topCount = 0;
      
      ArrayResize(priceHighs, lookback_bars);
      ArrayResize(volumes, lookback_bars);
      ArrayResize(topBars, lookback_bars);
      
      // Identificar topos locais
      for(int i = 2; i < lookback_bars && i < Bars(symbol, tf) - 2; i++)
      {
         double high = iHigh(symbol, tf, i);
         double prevHigh = iHigh(symbol, tf, i + 1);
         double nextHigh = iHigh(symbol, tf, i - 1);
         
         if(high > prevHigh && high > nextHigh)
         {
            priceHighs[topCount] = high;
            volumes[topCount] = iVolume(symbol, tf, i);
            topBars[topCount] = i;
            topCount++;
         }
      }
      
      if(topCount < 2)
         return false;
      
      // Comparar últimos dois topos
      double lastTop = priceHighs[topCount - 1];
      double prevTop = priceHighs[topCount - 2];
      long lastVol = volumes[topCount - 1];
      long prevVol = volumes[topCount - 2];
      
      // Último topo mais alto que anterior, mas volume menor
      if(lastTop > prevTop && lastVol <= prevVol * min_ratio)
      {
         return true; // Divergência confirmada
      }
      
      // Se houver 3+ topos, verificar tendência geral
      if(topCount >= 3)
      {
         double firstTop = priceHighs[0];
         long firstVol = volumes[0];
         
         // Tendência geral: preço subindo, volume descendo
         if(lastTop > firstTop && lastVol <= firstVol * min_ratio)
         {
            return true;
         }
      }
   }
   else // VOL_FOR_BUY
   {
      // Para compra (VOL_FOR_BUY):
      // Dois últimos fundos de preço
      // Último fundo de preço mais baixo que o anterior
      // Se volume no último fundo não acompanha (volume menor) → fraqueza vendedora
      
      double priceLows[];
      long volumes[];
      int lowBars[];
      int lowCount = 0;
      
      ArrayResize(priceLows, lookback_bars);
      ArrayResize(volumes, lookback_bars);
      ArrayResize(lowBars, lookback_bars);
      
      // Identificar fundos locais
      for(int i = 2; i < lookback_bars && i < Bars(symbol, tf) - 2; i++)
      {
         double low = iLow(symbol, tf, i);
         double prevLow = iLow(symbol, tf, i + 1);
         double nextLow = iLow(symbol, tf, i - 1);
         
         if(low < prevLow && low < nextLow)
         {
            priceLows[lowCount] = low;
            volumes[lowCount] = iVolume(symbol, tf, i);
            lowBars[lowCount] = i;
            lowCount++;
         }
      }
      
      if(lowCount < 2)
         return false;
      
      // Comparar últimos dois fundos
      double lastBottom = priceLows[lowCount - 1];
      double prevBottom = priceLows[lowCount - 2];
      long lastVol = volumes[lowCount - 1];
      long prevVol = volumes[lowCount - 2];
      
      // Último fundo mais baixo que anterior, mas volume menor
      if(lastBottom < prevBottom && lastVol <= prevVol * min_ratio)
      {
         return true; // Divergência confirmada
      }
      
      // Se houver 3+ fundos, verificar tendência geral
      if(lowCount >= 3)
      {
         double firstBottom = priceLows[0];
         long firstVol = volumes[0];
         
         // Tendência geral: preço descendo, volume descendo também (fraqueza vendedora)
         if(lastBottom < firstBottom && lastVol <= firstVol * min_ratio)
         {
            return true;
         }
      }
   }
   
   return false; // Nenhuma divergência detectada
}

