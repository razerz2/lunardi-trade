//+------------------------------------------------------------------+
//|                                            lunardi-trade.mq5     |
//|                                  Expert Advisor - SMC + Volume   |
//+------------------------------------------------------------------+
#property copyright "Lunardi Trade"
#property version   "1.00"
#property strict

#include <lunardi_trade/MarketStructure.mqh>
#include <lunardi_trade/VolumeAnalysis.mqh>
#include <lunardi_trade/TradeManager.mqh>
#include <lunardi_trade/DatabaseLogger.mqh>
#include <lunardi_trade/ControlFlags.mqh>
#include <lunardi_trade/SymbolSync.mqh>

//+------------------------------------------------------------------+
//| Inputs do Expert Advisor                                         |
//+------------------------------------------------------------------+
input group "=== Timeframes ==="
input ENUM_TIMEFRAMES HTF = PERIOD_H1;              // Higher Time Frame
input ENUM_TIMEFRAMES LTF = PERIOD_M15;             // Lower Time Frame

input group "=== Risk Management ==="
input double RiskPerTrade = 1.0;                    // Risk per Trade (%)
input int StopLossPipsMin = 10;                     // Stop Loss Min (pips)
input int StopLossPipsMax = 50;                     // Stop Loss Max (pips)
input double RiskRewardRatio = 2.0;                 // Risk:Reward Ratio

input group "=== Trading Settings ==="
input bool AllowLong = true;                        // Permitir Long
input bool AllowShort = true;                       // Permitir Short
input int MagicNumber = 123456;                     // Magic Number
input int MaxPositions = 1;                         // Máximo de posições simultâneas

input group "=== Volume Analysis ==="
input int VolumeLookback = 20;                      // Lookback para análise de volume
input double HVNThreshold = 1.5;                    // Threshold HVN (múltiplo da média)

input group "=== Database ==="
input string SqliteDbPath = "C:\\lunardi-trade\\lunardi_trade.sqlite"; // Caminho do SQLite

input group "=== Control ==="
input int ControlCheckInterval = 60;                // Intervalo verificação controle (segundos)

//+------------------------------------------------------------------+
//| Variáveis globais                                                |
//+------------------------------------------------------------------+
CMarketStructure marketStructure;
CVolumeAnalysis volumeAnalysis;
CTradeManager tradeManager;
CDatabaseLogger dbLogger;
CControlFlags controlFlags;
CSymbolSync symbolSync;

datetime lastControlCheck = 0;
datetime lastSymbolSyncCheck = 0;
POI currentPOI;
bool hasActiveSetup = false;

//+------------------------------------------------------------------+
//| Função auxiliar para criar JSON de POI                           |
//+------------------------------------------------------------------+
string EncodePOIToJSON(POI &poi)
{
   string poiType = (poi.type == POI_SUPPLY) ? "supply" : "demand";
   return StringFormat("{\"type\":\"%s\",\"price_high\":%.5f,\"price_low\":%.5f}", 
                       poiType, poi.price_high, poi.price_low);
}

//+------------------------------------------------------------------+
//| Função auxiliar para criar JSON de OrderBlock                    |
//+------------------------------------------------------------------+
string EncodeOrderBlockToJSON(OrderBlock &ob)
{
   string direction = (ob.direction == DIR_UP) ? "up" : "down";
   return StringFormat("{\"direction\":\"%s\",\"price_high\":%.5f,\"price_low\":%.5f}", 
                       direction, ob.price_high, ob.price_low);
}

//+------------------------------------------------------------------+
//| Função auxiliar para criar JSON de CHoCH                         |
//+------------------------------------------------------------------+
string EncodeChoCHToJSON()
{
   return "{\"detected\":true}";
}

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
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
   
   marketStructure.Initialize(HTF, LTF);
   volumeAnalysis.Initialize(VolumeLookback, HVNThreshold);
   tradeManager.Initialize(MagicNumber, RiskPerTrade, StopLossPipsMin, StopLossPipsMax, RiskRewardRatio);
   
   // Criar tabelas no banco se não existirem
   dbLogger.CreateTablesIfNotExists();
   
   // Criar registro inicial de controle se não existir
   controlFlags.EnsureInitialFlag();
   
   // Sincronizar símbolos na inicialização
   symbolSync.SyncAllSymbolsToDatabase();
   
   dbLogger.LogMessage("info", "EA lunardi-trade iniciado com sucesso");
   dbLogger.UpdateRobotStatus("idle", "EA inicializado e aguardando operação");
   
   Print("EA lunardi-trade inicializado com sucesso");
   Print("HTF: ", EnumToString(HTF), " | LTF: ", EnumToString(LTF));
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
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // Verificar pedido de resincronização de símbolos (a cada 30 segundos)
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
         tradeManager.ManageOpenPositions();
         return;
      }
      else if(status == "restart")
      {
         // Resetar estado interno
         hasActiveSetup = false;
         marketStructure.Reset();
         dbLogger.UpdateRobotStatus("idle", "EA reiniciado via controle");
         dbLogger.LogMessage("info", "EA reiniciado via controle");
         controlFlags.SetTradingStatus("start"); // Voltar para start após restart
      }
   }
   
   // Verificar se pode operar
   string tradingStatus = controlFlags.GetTradingStatus();
   if(tradingStatus != "start" && tradingStatus != "restart")
      return;
   
   // Verificar limite de posições
   if(tradeManager.CountPositions() >= MaxPositions)
   {
      dbLogger.UpdateRobotStatus("trade_management", "Limite de posições atingido - gerenciando trades");
      tradeManager.ManageOpenPositions();
      return;
   }
   
   // Analisar estrutura de mercado no HTF
   dbLogger.UpdateRobotStatus("scanning_htf", "Buscando POIs no HTF");
   marketStructure.UpdateMarketStructure();
   
   // Buscar POIs ativos no HTF
   POI poi;
   if(marketStructure.GetActivePOI(poi))
   {
      // Atualizar POI atual
      currentPOI = poi;
      // Verificar se preço está próximo ao POI
      double currentPrice = (Ask() + Bid()) / 2.0;
      double poiCenter = (poi.price_high + poi.price_low) / 2.0;
      double distance = MathAbs(currentPrice - poiCenter);
      double poiRange = poi.price_high - poi.price_low;
      
      // Se estiver dentro ou próximo ao POI (até 1.5x o range)
      if(distance <= poiRange * 1.5)
      {
         // Preço dentro da zona POI
         string poiJson = EncodePOIToJSON(poi);
         dbLogger.UpdateRobotStatus("in_poi", "Preço dentro da zona POI", poiJson);
         
         // Analisar volume
         dbLogger.UpdateRobotStatus("checking_volume", "Verificando divergência / HVN", poiJson);
         ENUM_DIRECTION volumeDirection = (poi.type == POI_SUPPLY) ? DIR_UP : DIR_DOWN;
         bool hasDivergence = volumeAnalysis.HasVolumeDivergence(VolumeLookback, volumeDirection);
         double hvnPrice = volumeAnalysis.GetHVNPriceInZone(poi);
         bool hasHVN = (hvnPrice > 0 && MathAbs(currentPrice - hvnPrice) <= poiRange * 0.5);
         
         // Verificar CHoCH no LTF
         bool hasChoCH = marketStructure.CheckChoCH();
         
         // Determinar sinal de volume
         string volumeSignal = "none";
         if(hasDivergence && hasHVN) volumeSignal = "both";
         else if(hasDivergence) volumeSignal = "divergence";
         else if(hasHVN) volumeSignal = "hvn";
         
         if(hasChoCH && (hasDivergence || hasHVN))
         {
            // Volume confirmado
            string chochJson = EncodeChoCHToJSON();
            dbLogger.UpdateRobotStatus("volume_ok", "Volume confirmado", poiJson, volumeSignal);
            dbLogger.UpdateRobotStatus("choch_detected", "CHoCH detectado", poiJson, volumeSignal, chochJson);
            
            // Buscar Order Block após CHoCH
            OrderBlock ob;
            if(marketStructure.GetOrderBlockAfterChoCH(ob))
            {
               string obJson = EncodeOrderBlockToJSON(ob);
               dbLogger.UpdateRobotStatus("waiting_retest", "Aguardando reteste do OB", poiJson, volumeSignal, chochJson, obJson);
               
               // Verificar se preço está testando o Order Block
               if(IsPriceTestingOrderBlock(ob, currentPrice))
               {
                  // Setup completo! Abrir trade
                  ExecuteTrade(poi, ob, hasDivergence, hasHVN);
               }
            }
         }
      }
   }
   
   // Se não encontrou POI, voltar para idle
   if(!marketStructure.GetActivePOI(poi))
   {
      dbLogger.UpdateRobotStatus("idle", "Aguardando novo setup");
   }
   
   // Gerenciar posições abertas
   if(tradeManager.CountPositions() > 0)
   {
      dbLogger.UpdateRobotStatus("trade_management", "Gerenciando posições abertas");
   }
   tradeManager.ManageOpenPositions();
}

//+------------------------------------------------------------------+
//| Verificar se preço está testando Order Block                    |
//+------------------------------------------------------------------+
bool IsPriceTestingOrderBlock(OrderBlock &ob, double currentPrice)
{
   double tolerance = SymbolInfoDouble(_Symbol, SYMBOL_POINT) * 10; // 10 pontos de tolerância
   
   if(ob.direction == DIR_UP) // Order Block de compra
   {
      return(currentPrice >= ob.price_low - tolerance && currentPrice <= ob.price_high + tolerance);
   }
   else // Order Block de venda
   {
      return(currentPrice <= ob.price_high + tolerance && currentPrice >= ob.price_low - tolerance);
   }
}

//+------------------------------------------------------------------+
//| Executar trade após setup completo                              |
//+------------------------------------------------------------------+
void ExecuteTrade(POI &poi, OrderBlock &ob, bool hasDivergence, bool hasHVN)
{
   // Determinar direção do trade
   bool isLong = (poi.type == POI_DEMAND && ob.direction == DIR_UP);
   bool isShort = (poi.type == POI_SUPPLY && ob.direction == DIR_DOWN);
   
   // Verificar se está permitido
   if((isLong && !AllowLong) || (isShort && !AllowShort))
      return;
   
   // Calcular SL baseado no topo/fundo que causou o CHoCH
   double sl = 0;
   double entry = (Ask() + Bid()) / 2.0;
   
   if(isLong)
   {
      entry = Ask();
      sl = ob.price_low - (SymbolInfoDouble(_Symbol, SYMBOL_POINT) * StopLossPipsMin);
      // Ajustar SL se muito próximo
      double minSL = entry - (SymbolInfoDouble(_Symbol, SYMBOL_POINT) * StopLossPipsMax);
      if(sl < minSL) sl = minSL;
   }
   else
   {
      entry = Bid();
      sl = ob.price_high + (SymbolInfoDouble(_Symbol, SYMBOL_POINT) * StopLossPipsMin);
      double maxSL = entry + (SymbolInfoDouble(_Symbol, SYMBOL_POINT) * StopLossPipsMax);
      if(sl > maxSL) sl = maxSL;
   }
   
   // Calcular TP
   double slDistance = MathAbs(entry - sl);
   double tp = 0;
   if(isLong)
      tp = entry + (slDistance * RiskRewardRatio);
   else
      tp = entry - (slDistance * RiskRewardRatio);
   
   // Determinar sinal de volume
   string volumeSignal = "none";
   if(hasDivergence && hasHVN) volumeSignal = "both";
   else if(hasDivergence) volumeSignal = "divergence";
   else if(hasHVN) volumeSignal = "hvn";
   
   // Abrir ordem
   ulong ticket = 0;
   if(isLong)
      ticket = tradeManager.OpenBuy(entry, sl, tp);
   else
      ticket = tradeManager.OpenSell(entry, sl, tp);
   
   if(ticket > 0)
   {
      // Registrar trade no banco
      string poiTypeStr = (poi.type == POI_SUPPLY) ? "supply" : "demand";
      string setupDesc = StringFormat("POI: %s | OrderBlock %s | Volume: %s", 
                                       poiTypeStr, 
                                       EnumToString(ob.direction), 
                                       volumeSignal);
      
      dbLogger.LogTradeOpened(ticket, 
                             _Symbol, 
                             isLong ? "buy" : "sell",
                             tradeManager.GetLastLotSize(),
                             entry,
                             sl,
                             tp,
                             EnumToString(HTF),
                             EnumToString(LTF),
                             poiTypeStr,
                             volumeSignal,
                             setupDesc);
      
      // Atualizar status
      string obJson = EncodeOrderBlockToJSON(ob);
      string poiJson = EncodePOIToJSON(poi);
      string chochJson = EncodeChoCHToJSON();
      dbLogger.UpdateRobotStatus("entry_triggered", 
                                StringFormat("Entrada executada - Ticket: %I64u", ticket),
                                poiJson, volumeSignal, chochJson, obJson);
      
      hasActiveSetup = false;
      dbLogger.LogMessage("info", StringFormat("Trade aberto: Ticket %I64u | %s | Entry: %.5f", 
                                               ticket, isLong ? "BUY" : "SELL", entry));
   }
   else
   {
      // Erro ao abrir trade
      dbLogger.UpdateRobotStatus("error", "Erro ao executar entrada", "", volumeSignal, "", "", 
                                "Falha ao abrir ordem");
   }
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
         }
      }
   }
}

