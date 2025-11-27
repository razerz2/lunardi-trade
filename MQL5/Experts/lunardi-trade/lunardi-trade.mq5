//+------------------------------------------------------------------+
//|                                            lunardi-trade.mq5     |
//|                                  Expert Advisor - SMC + Volume   |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property version   "2.00"
#property strict

#include <SMC/MarketStructure.mqh>
#include <SMC/Liquidity.mqh>
#include <Volume/VolumeAnalysis.mqh>
#include <Volume/VolumeProfile.mqh>
#include <Context/HTFContext.mqh>
#include <Trade/TradeManager.mqh>
#include <lunardi_trade/DatabaseLogger.mqh>
#include <lunardi_trade/ControlFlags.mqh>
#include <lunardi_trade/SymbolSync.mqh>

//+------------------------------------------------------------------+
//| Inputs do Expert Advisor                                         |
//+------------------------------------------------------------------+
input group "=== Timeframes ==="
input ENUM_TIMEFRAMES InpHTF = PERIOD_H1;              // Higher Time Frame
input ENUM_TIMEFRAMES InpLTF = PERIOD_M5;              // Lower Time Frame

input group "=== Volume Filters ==="
input bool InpUseVolumeDivergence = true;              // Usar Divergência de Volume
input bool InpUseVolumeProfileHVN = true;              // Usar HVN do Volume Profile

input group "=== Parâmetros de Volume ==="
input int    InpVolumeLookbackBars   = 20;             // Lookback para análise de volume
input double InpMinDivergenceRatio   = 0.85;           // Razão mínima para divergência
input int    InpVPBarsLookback       = 100;            // Lookback para Volume Profile
input int    InpVPPriceBins          = 40;             // Bins de preço para VP
input double InpHVNMinFactor         = 1.5;            // Fator mínimo para HVN

input group "=== Parâmetros de Liquidez ==="
input bool InpUseLiquiditySweep      = true;           // Usar Liquidity Sweep
input int  InpLiquidityLookbackBars  = 20;             // Lookback para liquidez
input int  InpLiquidityMaxRetestBars = 5;              // Máx barras para reteste

input group "=== Risk Management ==="
input double InpRiskPerTradePercent  = 1.0;            // Risk per Trade (%)
input double InpRR                   = 2.0;            // Risk:Reward Ratio

input group "=== Trading Settings ==="
input int MagicNumber = 123456;                        // Magic Number
input int MaxPositions = 1;                            // Máximo de posições simultâneas

input group "=== Database ==="
input string SqliteDbPath = "C:\\lunardi-trade\\lunardi_trade.sqlite"; // Caminho do SQLite

input group "=== Control ==="
input int ControlCheckInterval = 60;                   // Intervalo verificação controle (segundos)

//+------------------------------------------------------------------+
//| Variáveis globais                                                |
//+------------------------------------------------------------------+
CDatabaseLogger dbLogger;
CControlFlags controlFlags;
CSymbolSync symbolSync;

SMCContext g_ctx;  // Contexto global da estratégia

datetime lastControlCheck = 0;
datetime lastSymbolSyncCheck = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   // Validar relação HTF/LTF
   if(InpLTF >= InpHTF)
   {
      Print("ERRO: InpLTF deve ser menor que InpHTF (LTF < HTF).");
      return(INIT_PARAMETERS_INCORRECT);
   }
   
   // Inicializar componentes
   if(!dbLogger.Initialize(SqliteDbPath))
   {
      Print("ERRO: Falha ao inicializar DatabaseLogger");
      return(INIT_FAILED);
   }
   
   if(!controlFlags.Initialize(SqliteDbPath))
   {
      Print("ERRO: Falha ao inicializar ControlFlags");
      return(INIT_FAILED);
   }
   
   if(!symbolSync.Initialize(SqliteDbPath))
   {
      Print("ERRO: Falha ao inicializar SymbolSync");
      return(INIT_FAILED);
   }
   
   // Criar tabelas no banco se não existirem
   dbLogger.CreateTablesIfNotExists();
   
   // Criar registro inicial de controle se não existir
   controlFlags.EnsureInitialFlag();
   
   // Sincronizar símbolos na inicialização
   symbolSync.SyncAllSymbolsToDatabase();
   
   // Inicializar contexto
   g_ctx.Initialize();
   
   dbLogger.LogMessage("info", "EA lunardi-trade iniciado com sucesso");
   dbLogger.UpdateRobotStatus("idle", "EA inicializado e aguardando operação");
   
   Print("EA lunardi-trade inicializado com sucesso");
   Print("HTF: ", EnumToString(InpHTF), " | LTF: ", EnumToString(InpLTF));
   Print("Banco de dados: ", SqliteDbPath);
   
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   dbLogger.UpdateRobotStatus("idle", "EA encerrado. Razão: " + IntegerToString(reason));
   dbLogger.LogMessage("info", "EA lunardi-trade encerrado. Razão: " + IntegerToString(reason));
   Print("EA lunardi-trade encerrado");
}

//+------------------------------------------------------------------+
//| Atualizar contexto (HTF / LTF / Volume / Liquidez)               |
//+------------------------------------------------------------------+
void UpdateContext()
{
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   // 1. Tendência HTF
   g_ctx.htf_trend = GetHTFTrend(InpHTF);
   
   // 2. POI HTF na direção da tendência
   if(!FindHTFPOI(InpHTF, g_ctx.htf_trend, g_ctx.htf_poi))
   {
      g_ctx.htf_poi_touched = false;
      return;
   }
   
   // 3. Verificar toque no POI
   double tolerance = 3 * _Point;
   g_ctx.htf_poi_touched = IsPriceTouchingPOI(g_ctx.htf_poi, bid, tolerance);
   
   // 4. Liquidity Sweep (opcional)
   g_ctx.liquidity_sweep_detected = false;
   g_ctx.liquidity_sweep_level    = 0.0;
   
   if(InpUseLiquiditySweep)
   {
      double level = 0.0;
      if(DetectLiquiditySweep(InpHTF, InpLiquidityLookbackBars, InpLiquidityMaxRetestBars, level))
      {
         g_ctx.liquidity_sweep_detected = true;
         g_ctx.liquidity_sweep_level    = level;
      }
   }
   
   // 5. Volume Divergence (se habilitado)
   g_ctx.vol_divergence_ok = false;
   
   if(InpUseVolumeDivergence)
   {
      ENUM_VOLUME_DIRECTION vol_dir =
         (g_ctx.htf_poi.type == ZONE_SUPPLY ? VOL_FOR_SELL : VOL_FOR_BUY);
      
      g_ctx.vol_divergence_ok = CheckVolumeDivergence(InpHTF,
                                                      vol_dir,
                                                      InpVolumeLookbackBars,
                                                      InpMinDivergenceRatio);
   }
   
   // 6. Volume Profile / HVN (se habilitado)
   g_ctx.vol_hvn_ok = false;
   g_ctx.hvn_price  = 0.0;
   
   if(InpUseVolumeProfileHVN)
   {
      double hvn = 0.0;
      if(DetectHVNInZone(InpHTF,
                         g_ctx.htf_poi.price_low,
                         g_ctx.htf_poi.price_high,
                         InpVPBarsLookback,
                         InpVPPriceBins,
                         InpHVNMinFactor,
                         hvn))
      {
         g_ctx.vol_hvn_ok = true;
         g_ctx.hvn_price  = hvn;
      }
   }
}

//+------------------------------------------------------------------+
//| Definição de "setup candidato" (após toque no POI + volume)      |
//+------------------------------------------------------------------+
void EvaluateSetupCandidate()
{
   if(g_ctx.state != SETUP_NONE)
      return;
   
   // Condição 1: preço tocou o POI do HTF
   if(!g_ctx.htf_poi_touched)
      return;
   
   // Condição 2: filtro de volume (pelo menos um)
   bool volume_ok = false;
   
   if(InpUseVolumeDivergence && g_ctx.vol_divergence_ok)
      volume_ok = true;
   
   if(InpUseVolumeProfileHVN && g_ctx.vol_hvn_ok)
      volume_ok = true;
   
   if(!volume_ok)
      return;
   
   // Condição 3 (opcional): Liquidity Sweep
   // Se quiser tornar obrigatório, descomente a linha abaixo
   // if(InpUseLiquiditySweep && !g_ctx.liquidity_sweep_detected) return;
   
   // Definir direção da oportunidade e estado
   if(g_ctx.htf_poi.type == ZONE_SUPPLY)
      g_ctx.candidate_order_type = ORDER_TYPE_SELL;
   else
      g_ctx.candidate_order_type = ORDER_TYPE_BUY;
   
   g_ctx.state = SETUP_AWAITING_CHOCH;
   
   // Log do estado
   string poiTypeStr = (g_ctx.htf_poi.type == ZONE_SUPPLY) ? "Supply" : "Demand";
   dbLogger.UpdateRobotStatus("awaiting_choch", 
                             StringFormat("Setup candidato identificado - POI: %s | Volume OK", poiTypeStr));
}

//+------------------------------------------------------------------+
//| Detecção de CHoCH no LTF e criação do OB                         |
//+------------------------------------------------------------------+
void ProcessCHoCHAndOB()
{
   if(g_ctx.state != SETUP_AWAITING_CHOCH)
      return;
   
   ENUM_TREND_DIRECTION old_trend, new_trend;
   double swing_high = 0.0, swing_low = 0.0;
   
   if(!DetectCHoCH(InpLTF, old_trend, new_trend, swing_high, swing_low))
      return;
   
   // Verificar se CHoCH vai na direção compatível com a direção de trade desejada
   if(g_ctx.candidate_order_type == ORDER_TYPE_SELL && new_trend != TREND_BEARISH)
      return;
   
   if(g_ctx.candidate_order_type == ORDER_TYPE_BUY && new_trend != TREND_BULLISH)
      return;
   
   // Criar OB no LTF
   POIZone ob;
   if(!BuildOBFromCHoCH(InpLTF, new_trend, swing_high, swing_low, ob))
      return;
   
   g_ctx.ltf_ob_zone     = ob;
   g_ctx.choch_detected  = true;
   g_ctx.choch_swing_high = swing_high;
   g_ctx.choch_swing_low  = swing_low;
   g_ctx.choch_old_trend  = old_trend;
   g_ctx.choch_new_trend  = new_trend;
   
   g_ctx.state = SETUP_AWAITING_RETEST;
   
   // Log do estado
   string newTrendStr = (new_trend == TREND_BULLISH) ? "Bullish" : "Bearish";
   dbLogger.UpdateRobotStatus("awaiting_retest", 
                             StringFormat("CHoCH detectado - Nova tendência: %s | Aguardando reteste do OB", newTrendStr));
}

//+------------------------------------------------------------------+
//| Entrada no Reteste do OB (regra final de entrada)                |
//+------------------------------------------------------------------+
void ProcessRetestAndEntry()
{
   if(g_ctx.state != SETUP_AWAITING_RETEST)
      return;
   
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   
   double price = (g_ctx.candidate_order_type == ORDER_TYPE_BUY ? ask : bid);
   
   // Ver se o preço está dentro da OB do LTF
   double tolerance = 2 * _Point;
   if(!IsPriceTouchingPOI(g_ctx.ltf_ob_zone, price, tolerance))
      return;
   
   // Calcular SL (extremo que causou o CHoCH)
   if(g_ctx.candidate_order_type == ORDER_TYPE_BUY)
   {
      g_ctx.entry_price = price;
      g_ctx.sl_price    = MathMin(g_ctx.ltf_ob_zone.price_low, g_ctx.choch_swing_low);
   }
   else
   {
      g_ctx.entry_price = price;
      g_ctx.sl_price    = MathMax(g_ctx.ltf_ob_zone.price_high, g_ctx.choch_swing_high);
   }
   
   double sl_points = MathAbs(g_ctx.entry_price - g_ctx.sl_price) / _Point;
   if(sl_points <= 0)
      return;
   
   // TP baseado em RR
   double tp_distance = sl_points * InpRR * _Point;
   if(g_ctx.candidate_order_type == ORDER_TYPE_BUY)
      g_ctx.tp_price = g_ctx.entry_price + tp_distance;
   else
      g_ctx.tp_price = g_ctx.entry_price - tp_distance;
   
   // Verificar limite de posições
   int currentPositions = 0;
   for(int i = 0; i < PositionsTotal(); i++)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket <= 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) == _Symbol)
         currentPositions++;
   }
   
   if(currentPositions >= MaxPositions)
   {
      dbLogger.UpdateRobotStatus("entry_blocked", "Limite de posições atingido");
      return;
   }
   
   // Chamar TradeManager para abrir ordem
   if(OpenSMCTrade(_Symbol,
                   g_ctx.candidate_order_type,
                   g_ctx.entry_price,
                   g_ctx.sl_price,
                   g_ctx.tp_price,
                   InpRiskPerTradePercent))
   {
      g_ctx.state = SETUP_IN_TRADE;
      
      // Log do trade
      string directionStr = (g_ctx.candidate_order_type == ORDER_TYPE_BUY) ? "BUY" : "SELL";
      string poiTypeStr = (g_ctx.htf_poi.type == ZONE_SUPPLY) ? "Supply" : "Demand";
      
      dbLogger.UpdateRobotStatus("entry_triggered", 
                                StringFormat("Entrada executada - %s | Entry: %.5f | SL: %.5f | TP: %.5f", 
                                            directionStr, g_ctx.entry_price, g_ctx.sl_price, g_ctx.tp_price));
      
      dbLogger.LogMessage("info", StringFormat("Trade SMC: %s | POI: %s | Entry: %.5f | SL: %.5f | TP: %.5f",
                                               directionStr, poiTypeStr, g_ctx.entry_price, g_ctx.sl_price, g_ctx.tp_price));
   }
   else
   {
      dbLogger.UpdateRobotStatus("entry_error", "Erro ao executar entrada");
   }
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // Verificar pedido de resincronização de símbolos
   if(TimeCurrent() - lastSymbolSyncCheck >= 30)
   {
      lastSymbolSyncCheck = TimeCurrent();
      
      if(symbolSync.IsSymbolResyncRequested())
      {
         Print("Pedido de resincronização de símbolos detectado. Iniciando sincronização...");
         symbolSync.SyncAllSymbolsToDatabase();
         dbLogger.LogMessage("info", "Sincronização de símbolos executada via pedido do painel");
      }
   }
   
   // Verificar controle do robô periodicamente
   if(TimeCurrent() - lastControlCheck >= ControlCheckInterval)
   {
      string status = controlFlags.GetTradingStatus();
      lastControlCheck = TimeCurrent();
      
      if(status == "stop")
      {
         // Não abrir novas posições, apenas gerenciar as existentes
         dbLogger.UpdateRobotStatus("idle", "Robô parado - gerenciando posições existentes");
         return;
      }
      else if(status == "restart")
      {
         // Resetar estado interno
         g_ctx.Initialize();
         dbLogger.UpdateRobotStatus("idle", "EA reiniciado via controle");
         dbLogger.LogMessage("info", "EA reiniciado via controle");
         controlFlags.SetTradingStatus("start"); // Voltar para start após restart
      }
   }
   
   // Verificar se pode operar
   string tradingStatus = controlFlags.GetTradingStatus();
   if(tradingStatus != "start" && tradingStatus != "restart")
      return;
   
   // Se já está em trade, apenas monitorar (pode adicionar trailing stop, etc.)
   if(g_ctx.state == SETUP_IN_TRADE)
   {
      // Verificar se ainda há posição aberta
      bool hasPosition = false;
      for(int i = 0; i < PositionsTotal(); i++)
      {
         ulong ticket = PositionGetTicket(i);
         if(ticket <= 0)
            continue;
         if(PositionGetString(POSITION_SYMBOL) == _Symbol)
         {
            hasPosition = true;
            break;
         }
      }
      
      // Se não há mais posição, resetar estado
      if(!hasPosition)
      {
         g_ctx.Initialize();
         dbLogger.UpdateRobotStatus("idle", "Posição fechada - resetando estado");
      }
      
      return;
   }
   
   // 1. Atualizar contexto de SMC + Volume + Liquidez
   UpdateContext();
   
   // 2. Se não há setup ativo, verificar se surgiu um candidato
   EvaluateSetupCandidate();
   
   // 3. Se estamos aguardando CHoCH, verificar CHoCH no LTF
   ProcessCHoCHAndOB();
   
   // 4. Se estamos aguardando reteste, verificar entrada
   ProcessRetestAndEntry();
}

//+------------------------------------------------------------------+
//| Função chamada quando uma posição é fechada                     |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction& trans,
                        const MqlTradeRequest& request,
                        const MqlTradeResult& result)
{
   if(trans.type == TRADE_TRANSACTION_DEAL_ADD)
   {
      if(HistoryDealSelect(trans.deal))
      {
         ENUM_DEAL_TYPE dealType = (ENUM_DEAL_TYPE)HistoryDealGetInteger(trans.deal, DEAL_TYPE);
         if(dealType == DEAL_TYPE_BALANCE || dealType == DEAL_TYPE_COMMISSION || 
            dealType == DEAL_TYPE_COMMISSION_DAILY || dealType == DEAL_TYPE_COMMISSION_MONTHLY ||
            dealType == DEAL_TYPE_COMMISSION_AGENT_DAILY || dealType == DEAL_TYPE_COMMISSION_AGENT_MONTHLY)
            return;
         
         if(HistoryDealGetInteger(trans.deal, DEAL_ENTRY) == DEAL_ENTRY_OUT)
         {
            // Posição foi fechada
            ulong ticket = HistoryDealGetInteger(trans.deal, DEAL_POSITION_ID);
            double profit = HistoryDealGetDouble(trans.deal, DEAL_PROFIT);
            double volume = HistoryDealGetDouble(trans.deal, DEAL_VOLUME);
            
            dbLogger.LogTradeClosed(ticket, 
                                   HistoryDealGetDouble(trans.deal, DEAL_PRICE),
                                   profit);
            
            // Resetar estado se era a nossa posição
            if(g_ctx.state == SETUP_IN_TRADE)
            {
               g_ctx.Initialize();
               dbLogger.UpdateRobotStatus("idle", "Trade fechado - resetando estado");
            }
         }
      }
   }
}
