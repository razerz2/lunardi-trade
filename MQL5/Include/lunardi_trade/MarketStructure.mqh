//+------------------------------------------------------------------+
//|                                           MarketStructure.mqh    |
//|                    Análise de estrutura de mercado (SMC)         |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Estruturas de dados                                              |
//+------------------------------------------------------------------+
enum ENUM_POI_TYPE
{
   POI_SUPPLY,      // Zona de oferta (para vendas)
   POI_DEMAND       // Zona de demanda (para compras)
};

enum ENUM_DIRECTION
{
   DIR_UP,          // Direção de alta
   DIR_DOWN         // Direção de baixa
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

struct StructurePoint
{
   double price;
   datetime time;
   bool isHigh;     // true = topo, false = fundo
   int bar_index;
};

//+------------------------------------------------------------------+
//| Classe para análise de estrutura de mercado (SMC)                |
//+------------------------------------------------------------------+
class CMarketStructure
{
private:
   ENUM_TIMEFRAMES m_htf;
   ENUM_TIMEFRAMES m_ltf;
   string m_symbol;
   
   POI m_pois[];
   int m_poiCount;
   
   StructurePoint m_structure[];
   int m_structureCount;
   
   bool m_lastTrend; // true = alta, false = baixa
   bool m_hasChoCH;
   OrderBlock m_lastOrderBlock;
   
public:
   CMarketStructure();
   ~CMarketStructure();
   
   void Initialize(ENUM_TIMEFRAMES htf, ENUM_TIMEFRAMES ltf);
   void UpdateMarketStructure();
   void Reset();
   
   bool GetActivePOI(POI &poi);
   bool CheckChoCH();
   bool GetOrderBlockAfterChoCH(OrderBlock &ob);
   
private:
   void IdentifyTrend();
   void IdentifyBOS();
   void IdentifyPOIs();
   bool IsPOIMitigated(POI &poi);
   void UpdateStructurePoints();
   bool DetectChoCHInLTF();
   void IdentifyOrderBlock();
};

//+------------------------------------------------------------------+
//| Construtor                                                       |
//+------------------------------------------------------------------+
CMarketStructure::CMarketStructure()
{
   m_htf = PERIOD_CURRENT;
   m_ltf = PERIOD_CURRENT;
   m_symbol = _Symbol;
   m_poiCount = 0;
   m_structureCount = 0;
   m_lastTrend = true;
   m_hasChoCH = false;
   ArrayResize(m_pois, 0);
   ArrayResize(m_structure, 0);
}

//+------------------------------------------------------------------+
//| Destrutor                                                        |
//+------------------------------------------------------------------+
CMarketStructure::~CMarketStructure()
{
}

//+------------------------------------------------------------------+
//| Inicializar timeframes                                           |
//+------------------------------------------------------------------+
void CMarketStructure::Initialize(ENUM_TIMEFRAMES htf, ENUM_TIMEFRAMES ltf)
{
   m_htf = htf;
   m_ltf = ltf;
}

//+------------------------------------------------------------------+
//| Atualizar análise de estrutura de mercado                        |
//+------------------------------------------------------------------+
void CMarketStructure::UpdateMarketStructure()
{
   // Atualizar pontos de estrutura
   UpdateStructurePoints();
   
   // Identificar tendência
   IdentifyTrend();
   
   // Identificar BOS
   IdentifyBOS();
   
   // Identificar POIs
   IdentifyPOIs();
   
   // Verificar CHoCH no LTF
   m_hasChoCH = DetectChoCHInLTF();
   
   if(m_hasChoCH)
   {
      IdentifyOrderBlock();
   }
}

//+------------------------------------------------------------------+
//| Resetar estado interno                                           |
//+------------------------------------------------------------------+
void CMarketStructure::Reset()
{
   m_poiCount = 0;
   m_structureCount = 0;
   m_hasChoCH = false;
   ArrayResize(m_pois, 0);
   ArrayResize(m_structure, 0);
}

//+------------------------------------------------------------------+
//| Obter POI ativo (não mitigado e próximo ao preço)                |
//+------------------------------------------------------------------+
bool CMarketStructure::GetActivePOI(POI &poi)
{
   double currentPrice = (SymbolInfoDouble(m_symbol, SYMBOL_BID) + 
                         SymbolInfoDouble(m_symbol, SYMBOL_ASK)) / 2.0;
   
   for(int i = 0; i < m_poiCount; i++)
   {
      if(!m_pois[i].mitigated)
      {
         // Verificar se preço está dentro ou próximo da zona
         double poiCenter = (m_pois[i].price_high + m_pois[i].price_low) / 2.0;
         double poiRange = m_pois[i].price_high - m_pois[i].price_low;
         double distance = MathAbs(currentPrice - poiCenter);
         
         if(distance <= poiRange * 2.0) // Dentro de 2x o range da zona
         {
            poi = m_pois[i];
            return true;
         }
      }
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Verificar se há CHoCH                                            |
//+------------------------------------------------------------------+
bool CMarketStructure::CheckChoCH()
{
   return m_hasChoCH;
}

//+------------------------------------------------------------------+
//| Obter Order Block após CHoCH                                     |
//+------------------------------------------------------------------+
bool CMarketStructure::GetOrderBlockAfterChoCH(OrderBlock &ob)
{
   if(m_hasChoCH)
   {
      ob = m_lastOrderBlock;
      return true;
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Atualizar pontos de estrutura (topos e fundos)                   |
//+------------------------------------------------------------------+
void CMarketStructure::UpdateStructurePoints()
{
   int barsToAnalyze = 100; // Analisar últimas 100 barras do HTF
   ArrayResize(m_structure, 0);
   m_structureCount = 0;
   
   for(int i = 2; i < barsToAnalyze && i < Bars(m_symbol, m_htf) - 1; i++)
   {
      double high = iHigh(m_symbol, m_htf, i);
      double low = iLow(m_symbol, m_htf, i);
      
      // Verificar se é um topo local (máximo entre vizinhos)
      bool isTop = (high > iHigh(m_symbol, m_htf, i + 1) && 
                   high > iHigh(m_symbol, m_htf, i - 1));
      
      // Verificar se é um fundo local (mínimo entre vizinhos)
      bool isBottom = (low < iLow(m_symbol, m_htf, i + 1) && 
                      low < iLow(m_symbol, m_htf, i - 1));
      
      if(isTop)
      {
         ArrayResize(m_structure, m_structureCount + 1);
         m_structure[m_structureCount].price = high;
         m_structure[m_structureCount].time = iTime(m_symbol, m_htf, i);
         m_structure[m_structureCount].isHigh = true;
         m_structure[m_structureCount].bar_index = i;
         m_structureCount++;
      }
      else if(isBottom)
      {
         ArrayResize(m_structure, m_structureCount + 1);
         m_structure[m_structureCount].price = low;
         m_structure[m_structureCount].time = iTime(m_symbol, m_htf, i);
         m_structure[m_structureCount].isHigh = false;
         m_structure[m_structureCount].bar_index = i;
         m_structureCount++;
      }
   }
}

//+------------------------------------------------------------------+
//| Identificar tendência atual                                      |
//+------------------------------------------------------------------+
void CMarketStructure::IdentifyTrend()
{
   if(m_structureCount < 2)
   {
      m_lastTrend = true; // Default
      return;
   }
   
   // Buscar últimos dois topos e dois fundos
   double lastHigh = 0, prevHigh = 0;
   double lastLow = 0, prevLow = 0;
   
   for(int i = m_structureCount - 1; i >= 0; i--)
   {
      if(m_structure[i].isHigh && lastHigh == 0)
         lastHigh = m_structure[i].price;
      else if(m_structure[i].isHigh && prevHigh == 0)
         prevHigh = m_structure[i].price;
      
      if(!m_structure[i].isHigh && lastLow == 0)
         lastLow = m_structure[i].price;
      else if(!m_structure[i].isHigh && prevLow == 0)
         prevLow = m_structure[i].price;
      
      if(lastHigh > 0 && prevHigh > 0 && lastLow > 0 && prevLow > 0)
         break;
   }
   
   // Tendência de alta: topos ascendentes e fundos ascendentes
   // Tendência de baixa: topos descendentes e fundos descendentes
   if(lastHigh > prevHigh && lastLow > prevLow)
      m_lastTrend = true; // Alta
   else if(lastHigh < prevHigh && lastLow < prevLow)
      m_lastTrend = false; // Baixa
}

//+------------------------------------------------------------------+
//| Identificar Break of Structure (BOS)                             |
//+------------------------------------------------------------------+
void CMarketStructure::IdentifyBOS()
{
   // BOS ocorre quando há quebra de estrutura
   // Para tendência de alta: quebra de topo anterior
   // Para tendência de baixa: quebra de fundo anterior
   
   if(m_structureCount < 3)
      return;
   
   double currentPrice = (SymbolInfoDouble(m_symbol, SYMBOL_BID) + 
                         SymbolInfoDouble(m_symbol, SYMBOL_ASK)) / 2.0;
   
   // Buscar último topo e último fundo significativos
   double lastSignificantHigh = 0;
   double lastSignificantLow = DBL_MAX;
   
   for(int i = m_structureCount - 1; i >= 0 && i > m_structureCount - 10; i--)
   {
      if(m_structure[i].isHigh && m_structure[i].price > lastSignificantHigh)
         lastSignificantHigh = m_structure[i].price;
      
      if(!m_structure[i].isHigh && m_structure[i].price < lastSignificantLow)
         lastSignificantLow = m_structure[i].price;
   }
   
   // Detectar BOS
   if(m_lastTrend && currentPrice > lastSignificantHigh)
   {
      // BOS de alta confirmado
   }
   else if(!m_lastTrend && currentPrice < lastSignificantLow)
   {
      // BOS de baixa confirmado
   }
}

//+------------------------------------------------------------------+
//| Identificar POIs (Supply/Demand Zones)                           |
//+------------------------------------------------------------------+
void CMarketStructure::IdentifyPOIs()
{
   ArrayResize(m_pois, 0);
   m_poiCount = 0;
   
   int barsLookback = 50;
   int minBarsInZone = 3;
   int maxBarsInZone = 10;
   
   // Identificar Supply Zones (zona de alta antes de queda)
   for(int i = 5; i < barsLookback && i < Bars(m_symbol, m_htf) - 5; i++)
   {
      // Verificar padrão de queda após alta
      double highAtI = iHigh(m_symbol, m_htf, i);
      double lowAtI = iLow(m_symbol, m_htf, i);
      
      // Verificar se há queda significativa após esta barra
      bool hasFallingMove = false;
      double lowestAfter = DBL_MAX;
      
      for(int j = i - 1; j >= 0 && j >= i - 10; j--)
      {
         if(iLow(m_symbol, m_htf, j) < lowAtI)
         {
            hasFallingMove = true;
            if(iLow(m_symbol, m_htf, j) < lowestAfter)
               lowestAfter = iLow(m_symbol, m_htf, j);
         }
      }
      
      if(hasFallingMove && (highAtI - lowestAfter) > (highAtI * 0.002)) // Queda de pelo menos 0.2%
      {
         // Encontrou possível Supply Zone
         POI poi;
         poi.type = POI_SUPPLY;
         poi.price_high = highAtI;
         
         // Expandir zona para incluir barras próximas
         double zoneLow = lowAtI;
         for(int k = i + 1; k < i + 3 && k < Bars(m_symbol, m_htf); k++)
         {
            if(iHigh(m_symbol, m_htf, k) > poi.price_high)
               poi.price_high = iHigh(m_symbol, m_htf, k);
            if(iLow(m_symbol, m_htf, k) < zoneLow)
               zoneLow = iLow(m_symbol, m_htf, k);
         }
         
         poi.price_low = zoneLow;
         poi.time_start = iTime(m_symbol, m_htf, i);
         poi.time_end = iTime(m_symbol, m_htf, i + 3);
         poi.mitigated = IsPOIMitigated(poi);
         poi.htf_bars_start = i;
         poi.htf_bars_end = i + 3;
         
         // Adicionar se não estiver mitigada
         if(!poi.mitigated)
         {
            ArrayResize(m_pois, m_poiCount + 1);
            m_pois[m_poiCount] = poi;
            m_poiCount++;
         }
      }
   }
   
   // Identificar Demand Zones (zona de baixa antes de alta)
   for(int i = 5; i < barsLookback && i < Bars(m_symbol, m_htf) - 5; i++)
   {
      double highAtI = iHigh(m_symbol, m_htf, i);
      double lowAtI = iLow(m_symbol, m_htf, i);
      
      // Verificar se há alta significativa após esta barra
      bool hasRisingMove = false;
      double highestAfter = 0;
      
      for(int j = i - 1; j >= 0 && j >= i - 10; j--)
      {
         if(iHigh(m_symbol, m_htf, j) > highAtI)
         {
            hasRisingMove = true;
            if(iHigh(m_symbol, m_htf, j) > highestAfter)
               highestAfter = iHigh(m_symbol, m_htf, j);
         }
      }
      
      if(hasRisingMove && (highestAfter - lowAtI) > (lowAtI * 0.002)) // Alta de pelo menos 0.2%
      {
         // Encontrou possível Demand Zone
         POI poi;
         poi.type = POI_DEMAND;
         poi.price_low = lowAtI;
         
         // Expandir zona
         double zoneHigh = highAtI;
         for(int k = i + 1; k < i + 3 && k < Bars(m_symbol, m_htf); k++)
         {
            if(iLow(m_symbol, m_htf, k) < poi.price_low)
               poi.price_low = iLow(m_symbol, m_htf, k);
            if(iHigh(m_symbol, m_htf, k) > zoneHigh)
               zoneHigh = iHigh(m_symbol, m_htf, k);
         }
         
         poi.price_high = zoneHigh;
         poi.time_start = iTime(m_symbol, m_htf, i);
         poi.time_end = iTime(m_symbol, m_htf, i + 3);
         poi.mitigated = IsPOIMitigated(poi);
         poi.htf_bars_start = i;
         poi.htf_bars_end = i + 3;
         
         if(!poi.mitigated)
         {
            ArrayResize(m_pois, m_poiCount + 1);
            m_pois[m_poiCount] = poi;
            m_poiCount++;
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Verificar se POI foi mitigada                                    |
//+------------------------------------------------------------------+
bool CMarketStructure::IsPOIMitigated(POI &poi)
{
   // POI é mitigada quando preço retorna à zona e fecha dentro dela
   int currentBar = iBars(m_symbol, m_htf) - 1;
   
   for(int i = currentBar; i >= 0 && i >= currentBar - 200; i--)
   {
      datetime barTime = iTime(m_symbol, m_htf, i);
      if(barTime <= poi.time_end)
         break;
      
      double close = iClose(m_symbol, m_htf, i);
      
      // Se fechou dentro da zona
      if(close >= poi.price_low && close <= poi.price_high)
      {
         // Verificar se foi um fechamento relevante (não apenas um toque)
         double bodySize = MathAbs(close - iOpen(m_symbol, m_htf, i));
         double zoneSize = poi.price_high - poi.price_low;
         
         if(bodySize > zoneSize * 0.3) // Pelo menos 30% do tamanho da zona
         {
            return true; // Mitigada
         }
      }
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Detectar CHoCH no LTF                                            |
//+------------------------------------------------------------------+
bool CMarketStructure::DetectChoCHInLTF()
{
   // CHoCH = Change of Character
   // Em tendência de alta: quebra de fundo significativo
   // Em tendência de baixa: quebra de topo significativo
   
   int barsToCheck = 30;
   double currentPrice = (SymbolInfoDouble(m_symbol, SYMBOL_BID) + 
                         SymbolInfoDouble(m_symbol, SYMBOL_ASK)) / 2.0;
   
   // Buscar últimos topos e fundos no LTF
   double lastHigh = 0, lastLow = DBL_MAX;
   int lastHighBar = -1, lastLowBar = -1;
   
   for(int i = 2; i < barsToCheck && i < Bars(m_symbol, m_ltf) - 1; i++)
   {
      double high = iHigh(m_symbol, m_ltf, i);
      double low = iLow(m_symbol, m_ltf, i);
      
      // Verificar se é topo local
      if(high > iHigh(m_symbol, m_ltf, i + 1) && 
         high > iHigh(m_symbol, m_ltf, i - 1))
      {
         if(high > lastHigh)
         {
            lastHigh = high;
            lastHighBar = i;
         }
      }
      
      // Verificar se é fundo local
      if(low < iLow(m_symbol, m_ltf, i + 1) && 
         low < iLow(m_symbol, m_ltf, i - 1))
      {
         if(low < lastLow)
         {
            lastLow = low;
            lastLowBar = i;
         }
      }
   }
   
   // Verificar CHoCH baseado na tendência do HTF
   if(m_lastTrend) // Tendência de alta no HTF
   {
      // CHoCH de alta para baixa: quebra de fundo significativo
      if(lastLowBar >= 0 && currentPrice < lastLow)
      {
         return true; // CHoCH detectado
      }
   }
   else // Tendência de baixa no HTF
   {
      // CHoCH de baixa para alta: quebra de topo significativo
      if(lastHighBar >= 0 && currentPrice > lastHigh)
      {
         return true; // CHoCH detectado
      }
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Identificar Order Block após CHoCH                               |
//+------------------------------------------------------------------+
void CMarketStructure::IdentifyOrderBlock()
{
   // Order Block é o último bloco de candles antes do CHoCH
   // que causou a quebra de estrutura
   
   int barsToCheck = 20;
   
   if(m_lastTrend) // Tendência era de alta, CHoCH quebrou fundo
   {
      // Buscar último fundo e identificar candles antes dele
      double lastLow = DBL_MAX;
      int lastLowBar = -1;
      
      for(int i = 2; i < barsToCheck && i < Bars(m_symbol, m_ltf) - 1; i++)
      {
         double low = iLow(m_symbol, m_ltf, i);
         if(low < lastLow)
         {
            lastLow = low;
            lastLowBar = i;
         }
      }
      
      if(lastLowBar >= 3)
      {
         // Order Block de venda: últimos 2-3 candles antes da quebra
         m_lastOrderBlock.direction = DIR_DOWN;
         m_lastOrderBlock.price_high = iHigh(m_symbol, m_ltf, lastLowBar + 2);
         m_lastOrderBlock.price_low = lastLow;
         
         for(int i = lastLowBar + 1; i <= lastLowBar + 2 && i < Bars(m_symbol, m_ltf); i++)
         {
            if(iHigh(m_symbol, m_ltf, i) > m_lastOrderBlock.price_high)
               m_lastOrderBlock.price_high = iHigh(m_symbol, m_ltf, i);
            if(iLow(m_symbol, m_ltf, i) < m_lastOrderBlock.price_low)
               m_lastOrderBlock.price_low = iLow(m_symbol, m_ltf, i);
         }
         
         m_lastOrderBlock.time = iTime(m_symbol, m_ltf, lastLowBar);
         m_lastOrderBlock.bar_index = lastLowBar;
      }
   }
   else // Tendência era de baixa, CHoCH quebrou topo
   {
      // Buscar último topo
      double lastHigh = 0;
      int lastHighBar = -1;
      
      for(int i = 2; i < barsToCheck && i < Bars(m_symbol, m_ltf) - 1; i++)
      {
         double high = iHigh(m_symbol, m_ltf, i);
         if(high > lastHigh)
         {
            lastHigh = high;
            lastHighBar = i;
         }
      }
      
      if(lastHighBar >= 3)
      {
         // Order Block de compra: últimos 2-3 candles antes da quebra
         m_lastOrderBlock.direction = DIR_UP;
         m_lastOrderBlock.price_low = iLow(m_symbol, m_ltf, lastHighBar + 2);
         m_lastOrderBlock.price_high = lastHigh;
         
         for(int i = lastHighBar + 1; i <= lastHighBar + 2 && i < Bars(m_symbol, m_ltf); i++)
         {
            if(iLow(m_symbol, m_ltf, i) < m_lastOrderBlock.price_low)
               m_lastOrderBlock.price_low = iLow(m_symbol, m_ltf, i);
            if(iHigh(m_symbol, m_ltf, i) > m_lastOrderBlock.price_high)
               m_lastOrderBlock.price_high = iHigh(m_symbol, m_ltf, i);
         }
         
         m_lastOrderBlock.time = iTime(m_symbol, m_ltf, lastHighBar);
         m_lastOrderBlock.bar_index = lastHighBar;
      }
   }
}

