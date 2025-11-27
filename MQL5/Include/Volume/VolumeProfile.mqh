//+------------------------------------------------------------------+
//|                                            VolumeProfile.mqh     |
//|                    Detecção de HVN via Volume Profile             |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Detectar HVN (High Volume Node) em uma zona de preço             |
//| tf: timeframe para análise                                       |
//| zone_low: limite inferior da zona                                |
//| zone_high: limite superior da zona                               |
//| bars_lookback: número de barras para analisar                    |
//| price_bins: número de bins de preço para discretizar             |
//| hvn_factor_min: fator mínimo acima da média para considerar HVN  |
//| hvn_price: preço do HVN encontrado (saída)                       |
//| Retorna: true se HVN encontrado                                  |
//+------------------------------------------------------------------+
bool DetectHVNInZone(ENUM_TIMEFRAMES tf,
                     double zone_low,
                     double zone_high,
                     int bars_lookback,
                     int price_bins,
                     double hvn_factor_min,
                     double &hvn_price)
{
   string symbol = _Symbol;
   hvn_price = 0.0;
   
   if(zone_low >= zone_high || bars_lookback < 5 || price_bins < 5)
      return false;
   
   // Criar array de bins para o volume
   long volumeBins[];
   double priceBins[];
   ArrayResize(volumeBins, price_bins);
   ArrayResize(priceBins, price_bins);
   
   // Inicializar bins
   double stepSize = (zone_high - zone_low) / price_bins;
   if(stepSize <= 0)
      return false;
   
   for(int i = 0; i < price_bins; i++)
   {
      volumeBins[i] = 0;
      priceBins[i] = zone_low + (stepSize * i) + (stepSize / 2.0); // Centro do bin
   }
   
   // Varrer barras e acumular volume por bin
   int barsToCheck = MathMin(bars_lookback, Bars(symbol, tf) - 1);
   
   for(int bar = 0; bar < barsToCheck; bar++)
   {
      double barHigh = iHigh(symbol, tf, bar);
      double barLow = iLow(symbol, tf, bar);
      long barVolume = iVolume(symbol, tf, bar);
      
      // Verificar se a barra intersecta a zona
      if(barHigh < zone_low || barLow > zone_high)
         continue;
      
      // Determinar quais bins a barra toca
      double intersectLow = MathMax(barLow, zone_low);
      double intersectHigh = MathMin(barHigh, zone_high);
      
      int startBin = (int)MathFloor((intersectLow - zone_low) / stepSize);
      int endBin = (int)MathCeil((intersectHigh - zone_low) / stepSize);
      
      startBin = MathMax(0, MathMin(startBin, price_bins - 1));
      endBin = MathMax(0, MathMin(endBin, price_bins - 1));
      
      // Distribuir volume pelos bins tocados
      int binsTouched = endBin - startBin + 1;
      if(binsTouched > 0)
      {
         // Calcular proporção do volume da barra que cai em cada bin
         // Usar o preço médio da barra para decidir qual bin recebe mais volume
         double barMidPrice = (barHigh + barLow) / 2.0;
         
         if(barMidPrice >= zone_low && barMidPrice <= zone_high)
         {
            int midBin = (int)MathFloor((barMidPrice - zone_low) / stepSize);
            midBin = MathMax(0, MathMin(midBin, price_bins - 1));
            
            // 50% do volume vai para o bin central, o resto distribui
            long midVolume = (long)(barVolume * 0.5);
            long remainingVolume = barVolume - midVolume;
            long perBinVolume = binsTouched > 1 ? remainingVolume / binsTouched : remainingVolume;
            
            volumeBins[midBin] += midVolume;
            
            for(int b = startBin; b <= endBin; b++)
            {
               if(b != midBin)
                  volumeBins[b] += perBinVolume;
            }
         }
         else
         {
            // Se o preço médio está fora, distribuir igualmente
            long perBinVolume = barVolume / binsTouched;
            for(int b = startBin; b <= endBin; b++)
            {
               volumeBins[b] += perBinVolume;
            }
         }
      }
   }
   
   // Calcular média de volume
   long totalVolume = 0;
   int activeBins = 0;
   
   for(int i = 0; i < price_bins; i++)
   {
      if(volumeBins[i] > 0)
      {
         totalVolume += volumeBins[i];
         activeBins++;
      }
   }
   
   if(activeBins == 0)
      return false;
   
   double avgVolume = (double)totalVolume / activeBins;
   double threshold = avgVolume * hvn_factor_min;
   
   // Encontrar bin com maior volume acima do threshold
   int hvnBin = -1;
   long maxVolume = 0;
   
   for(int i = 0; i < price_bins; i++)
   {
      if(volumeBins[i] > threshold && volumeBins[i] > maxVolume)
      {
         maxVolume = volumeBins[i];
         hvnBin = i;
      }
   }
   
   if(hvnBin >= 0)
   {
      hvn_price = priceBins[hvnBin];
      return true; // HVN encontrado
   }
   
   return false; // Nenhum HVN encontrado
}

