//+------------------------------------------------------------------+
//|                                              HTFContext.mqh      |
//|                    Estruturas de contexto para estratégia SMC     |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property strict

//+------------------------------------------------------------------+
//| Direção da tendência                                             |
//+------------------------------------------------------------------+
enum ENUM_TREND_DIRECTION
  {
   TREND_BULLISH = 1,
   TREND_BEARISH = -1,
   TREND_UNKNOWN = 0
  };

//+------------------------------------------------------------------+
//| Tipo de zona (Supply/Demand)                                     |
//+------------------------------------------------------------------+
enum ENUM_ZONE_TYPE
  {
   ZONE_DEMAND,
   ZONE_SUPPLY
  };

//+------------------------------------------------------------------+
//| Estrutura de POI (Point of Interest)                             |
//+------------------------------------------------------------------+
struct POIZone
  {
   ENUM_ZONE_TYPE type;
   double         price_low;
   double         price_high;
   datetime       created_time;
   bool           mitigated;
  };

//+------------------------------------------------------------------+
//| Estado do setup da estratégia                                    |
//+------------------------------------------------------------------+
enum ENUM_SETUP_STATE
  {
   SETUP_NONE = 0,
   SETUP_AWAITING_CHOCH,
   SETUP_AWAITING_RETEST,
   SETUP_IN_TRADE
  };

//+------------------------------------------------------------------+
//| Contexto completo da estratégia SMC                              |
//+------------------------------------------------------------------+
struct SMCContext
  {
   // HTF
   ENUM_TREND_DIRECTION htf_trend;
   POIZone              htf_poi;              // POI ativo
   bool                 htf_poi_touched;

   // Liquidez
   bool                 liquidity_sweep_detected;
   double               liquidity_sweep_level;

   // Volume
   bool                 vol_divergence_ok;
   bool                 vol_hvn_ok;
   double               hvn_price;

   // Direção da oportunidade (Buy/Sell)
   ENUM_ORDER_TYPE      candidate_order_type;

   // Estado da sequência
   ENUM_SETUP_STATE     state;

   // LTF / CHoCH
   bool                 choch_detected;
   double               choch_swing_high;
   double               choch_swing_low;
   ENUM_TREND_DIRECTION choch_old_trend;
   ENUM_TREND_DIRECTION choch_new_trend;

   // Zona de OB no LTF para reteste
   POIZone              ltf_ob_zone;

   // Níveis de entrada e SL sugeridos
   double               entry_price;
   double               sl_price;
   double               tp_price;
   
   // Inicializar valores padrão
   void Initialize()
   {
      htf_trend = TREND_UNKNOWN;
      htf_poi.type = ZONE_DEMAND;
      htf_poi.price_low = 0.0;
      htf_poi.price_high = 0.0;
      htf_poi.created_time = 0;
      htf_poi.mitigated = true;
      htf_poi_touched = false;
      
      liquidity_sweep_detected = false;
      liquidity_sweep_level = 0.0;
      
      vol_divergence_ok = false;
      vol_hvn_ok = false;
      hvn_price = 0.0;
      
      candidate_order_type = ORDER_TYPE_BUY;
      
      state = SETUP_NONE;
      
      choch_detected = false;
      choch_swing_high = 0.0;
      choch_swing_low = 0.0;
      choch_old_trend = TREND_UNKNOWN;
      choch_new_trend = TREND_UNKNOWN;
      
      ltf_ob_zone.type = ZONE_DEMAND;
      ltf_ob_zone.price_low = 0.0;
      ltf_ob_zone.price_high = 0.0;
      ltf_ob_zone.created_time = 0;
      ltf_ob_zone.mitigated = false;
      
      entry_price = 0.0;
      sl_price = 0.0;
      tp_price = 0.0;
   }
  };

