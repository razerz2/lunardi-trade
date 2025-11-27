//+------------------------------------------------------------------+
//|                                             VolumeAnalysis.mqh   |
//|                    Análise de volume para confirmação            |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

#include <lunardi_trade/MarketStructure.mqh>

//+------------------------------------------------------------------+
//| Classe para análise de volume                                    |
//+------------------------------------------------------------------+
class CVolumeAnalysis
{
private:
   int m_lookback;
   double m_hvnThreshold;
   string m_symbol;
   
public:
   CVolumeAnalysis();
   ~CVolumeAnalysis();
   
   void Initialize(int lookback, double hvnThreshold);
   bool HasVolumeDivergence(int barsLookback, ENUM_DIRECTION direction);
   double GetHVNPriceInZone(POI &zone);
   
private:
   double GetAverageVolume(int bars);
   bool CheckDivergenceUp(int bars);
   bool CheckDivergenceDown(int bars);
   double CalculateHVNInRange(double priceLow, double priceHigh, int bars);
};

//+------------------------------------------------------------------+
//| Construtor                                                       |
//+------------------------------------------------------------------+
CVolumeAnalysis::CVolumeAnalysis()
{
   m_lookback = 20;
   m_hvnThreshold = 1.5;
   m_symbol = _Symbol;
}

//+------------------------------------------------------------------+
//| Destrutor                                                        |
//+------------------------------------------------------------------+
CVolumeAnalysis::~CVolumeAnalysis()
{
}

//+------------------------------------------------------------------+
//| Inicializar parâmetros                                           |
//+------------------------------------------------------------------+
void CVolumeAnalysis::Initialize(int lookback, double hvnThreshold)
{
   m_lookback = lookback;
   m_hvnThreshold = hvnThreshold;
}

//+------------------------------------------------------------------+
//| Verificar divergência de volume                                  |
//| direction: DIR_UP para vendas (divergência de alta),            |
//|            DIR_DOWN para compras (divergência de baixa)          |
//+------------------------------------------------------------------+
bool CVolumeAnalysis::HasVolumeDivergence(int barsLookback, ENUM_DIRECTION direction)
{
   if(direction == DIR_UP)
      return CheckDivergenceUp(barsLookback);
   else
      return CheckDivergenceDown(barsLookback);
}

//+------------------------------------------------------------------+
//| Verificar divergência de alta (para setup de venda)              |
//| Preço faz novos topos, mas volume diminui                        |
//+------------------------------------------------------------------+
bool CVolumeAnalysis::CheckDivergenceUp(int bars)
{
   if(bars < 5)
      return false;
   
   // Buscar últimos topos de preço
   double priceHighs[];
   long volumes[];
   int topIndices[];
   int topCount = 0;
   
   ArrayResize(priceHighs, bars);
   ArrayResize(volumes, bars);
   ArrayResize(topIndices, bars);
   
   // Identificar topos locais
   for(int i = 2; i < bars && i < Bars(m_symbol, PERIOD_CURRENT) - 2; i++)
   {
      double high = iHigh(m_symbol, PERIOD_CURRENT, i);
      double prevHigh = iHigh(m_symbol, PERIOD_CURRENT, i + 1);
      double nextHigh = iHigh(m_symbol, PERIOD_CURRENT, i - 1);
      
      if(high > prevHigh && high > nextHigh)
      {
         priceHighs[topCount] = high;
         volumes[topCount] = iVolume(m_symbol, PERIOD_CURRENT, i);
         topIndices[topCount] = i;
         topCount++;
      }
   }
   
   if(topCount < 2)
      return false;
   
   // Verificar se há pelo menos 2 topos com padrão divergente
   // Último topo mais alto que anterior, mas volume menor
   if(topCount >= 2)
   {
      double lastTop = priceHighs[topCount - 1];
      double prevTop = priceHighs[topCount - 2];
      long lastVol = volumes[topCount - 1];
      long prevVol = volumes[topCount - 2];
      
      // Preço fez topo mais alto, mas volume diminuiu
      if(lastTop > prevTop && lastVol < prevVol * 0.9) // Volume 10% menor
      {
         return true; // Divergência confirmada
      }
      
      // Se houver 3 topos, verificar tendência geral
      if(topCount >= 3)
      {
         double firstTop = priceHighs[0];
         long firstVol = volumes[0];
         
         // Tendência geral: preço subindo, volume descendo
         if(lastTop > firstTop && lastVol < firstVol * 0.85)
         {
            return true;
         }
      }
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Verificar divergência de baixa (para setup de compra)            |
//| Preço faz novos fundos, mas volume diminui                       |
//+------------------------------------------------------------------+
bool CVolumeAnalysis::CheckDivergenceDown(int bars)
{
   if(bars < 5)
      return false;
   
   // Buscar últimos fundos de preço
   double priceLows[];
   long volumes[];
   int bottomIndices[];
   int bottomCount = 0;
   
   ArrayResize(priceLows, bars);
   ArrayResize(volumes, bars);
   ArrayResize(bottomIndices, bars);
   
   // Identificar fundos locais
   for(int i = 2; i < bars && i < Bars(m_symbol, PERIOD_CURRENT) - 2; i++)
   {
      double low = iLow(m_symbol, PERIOD_CURRENT, i);
      double prevLow = iLow(m_symbol, PERIOD_CURRENT, i + 1);
      double nextLow = iLow(m_symbol, PERIOD_CURRENT, i - 1);
      
      if(low < prevLow && low < nextLow)
      {
         priceLows[bottomCount] = low;
         volumes[bottomCount] = iVolume(m_symbol, PERIOD_CURRENT, i);
         bottomIndices[bottomCount] = i;
         bottomCount++;
      }
   }
   
   if(bottomCount < 2)
      return false;
   
   // Verificar divergência
   if(bottomCount >= 2)
   {
      double lastBottom = priceLows[bottomCount - 1];
      double prevBottom = priceLows[bottomCount - 2];
      long lastVol = volumes[bottomCount - 1];
      long prevVol = volumes[bottomCount - 2];
      
      // Preço fez fundo mais baixo, mas volume diminuiu
      if(lastBottom < prevBottom && lastVol < prevVol * 0.9)
      {
         return true; // Divergência confirmada
      }
      
      if(bottomCount >= 3)
      {
         double firstBottom = priceLows[0];
         long firstVol = volumes[0];
         
         if(lastBottom < firstBottom && lastVol < firstVol * 0.85)
         {
            return true;
         }
      }
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Obter preço do High Volume Node (HVN) dentro da zona             |
//+------------------------------------------------------------------+
double CVolumeAnalysis::GetHVNPriceInZone(POI &zone)
{
   return CalculateHVNInRange(zone.price_low, zone.price_high, m_lookback * 2);
}

//+------------------------------------------------------------------+
//| Calcular HVN em uma faixa de preço                               |
//+------------------------------------------------------------------+
double CVolumeAnalysis::CalculateHVNInRange(double priceLow, double priceHigh, int bars)
{
   int steps = 20; // Discretizar a faixa em 20 níveis
   double stepSize = (priceHigh - priceLow) / steps;
   
   if(stepSize <= 0)
      return 0;
   
   long volumeByStep[];
   double priceByStep[];
   ArrayResize(volumeByStep, steps);
   ArrayResize(priceByStep, steps);
   
   // Inicializar
   for(int i = 0; i < steps; i++)
   {
      volumeByStep[i] = 0;
      priceByStep[i] = priceLow + (stepSize * i) + (stepSize / 2.0);
   }
   
   // Varrer barras e acumular volume por faixa de preço
   int barsToCheck = MathMin(bars, Bars(m_symbol, PERIOD_CURRENT) - 1);
   
   for(int bar = 0; bar < barsToCheck; bar++)
   {
      double high = iHigh(m_symbol, PERIOD_CURRENT, bar);
      double low = iLow(m_symbol, PERIOD_CURRENT, bar);
      long volume = iVolume(m_symbol, PERIOD_CURRENT, bar);
      
      // Verificar se barra intersecta a zona
      if(high < priceLow || low > priceHigh)
         continue;
      
      // Determinar quais steps a barra toca
      int startStep = (int)MathFloor((MathMax(low, priceLow) - priceLow) / stepSize);
      int endStep = (int)MathCeil((MathMin(high, priceHigh) - priceLow) / stepSize);
      
      startStep = MathMax(0, MathMin(startStep, steps - 1));
      endStep = MathMax(0, MathMin(endStep, steps - 1));
      
      // Distribuir volume pelos steps
      int stepsTouched = endStep - startStep + 1;
      if(stepsTouched > 0)
      {
         long volumePerStep = volume / stepsTouched;
         for(int s = startStep; s <= endStep; s++)
         {
            volumeByStep[s] += volumePerStep;
         }
      }
   }
   
   // Calcular média de volume
   long totalVolume = 0;
   for(int i = 0; i < steps; i++)
   {
      totalVolume += volumeByStep[i];
   }
   
   double avgVolume = (double)totalVolume / steps;
   double threshold = avgVolume * m_hvnThreshold;
   
   // Encontrar step com maior volume acima do threshold
   int hvnStep = -1;
   long maxVolume = 0;
   
   for(int i = 0; i < steps; i++)
   {
      if(volumeByStep[i] > threshold && volumeByStep[i] > maxVolume)
      {
         maxVolume = volumeByStep[i];
         hvnStep = i;
      }
   }
   
   if(hvnStep >= 0)
   {
      return priceByStep[hvnStep];
   }
   
   return 0; // Não encontrou HVN
}

//+------------------------------------------------------------------+
//| Obter volume médio                                               |
//+------------------------------------------------------------------+
double CVolumeAnalysis::GetAverageVolume(int bars)
{
   long total = 0;
   int count = 0;
   
   for(int i = 0; i < bars && i < Bars(m_symbol, PERIOD_CURRENT) - 1; i++)
   {
      total += iVolume(m_symbol, PERIOD_CURRENT, i);
      count++;
   }
   
   if(count > 0)
      return (double)total / count;
   
   return 0;
}

