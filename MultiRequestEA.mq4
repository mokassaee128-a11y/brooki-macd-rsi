#property strict
#property version   "1.00"
#property description "MultiRequestEA - A configurable multi-filter MT4 strategy (MA crossover + RSI/ADX filters, risk mgmt, trailing, breakeven, filters)"

// ==========================
// Inputs - Strategy Toggles
// ==========================
input bool   AllowBuy                = true;
input bool   AllowSell               = true;
input bool   OneTradePerBar          = true;
input int    MaxOpenTradesPerSymbol  = 1;       // includes both directions

// ==========================
// Inputs - Moving Average
// ==========================
input bool               UseMACrossover   = true;
input int                FastMAPeriod     = 12;
input int                SlowMAPeriod     = 26;
input ENUM_MA_METHOD     MAMethod         = MODE_EMA;
input ENUM_APPLIED_PRICE MAPrice          = PRICE_CLOSE;

// ==========================
// Inputs - RSI Filter
// ==========================
input bool   UseRSIFilter         = true;
input int    RSIPeriod            = 14;
input int    RSI_BuyLevel         = 55;  // Buy only if RSI >= level
input int    RSI_SellLevel        = 45;  // Sell only if RSI <= level

// ==========================
// Inputs - ADX Filter (trend strength and DI confirmation)
// ==========================
input bool   UseADXFilter         = false;
input int    ADXPeriod            = 14;
input double ADXMinStrength       = 20.0;

// ==========================
// Inputs - Risk Management
// ==========================
input bool   UseRiskPercent       = false; // if false, use FixedLot
input double RiskPercent          = 1.0;   // percent of balance per trade
input double FixedLot             = 0.10;

// ==========================
// Inputs - Stops and Targets
// ==========================
input bool   UseStopLoss          = true;
input int    StopLossPips         = 30;   // used when ATR stop disabled
input bool   UseTakeProfit        = true;
input int    TakeProfitPips       = 60;   // used when ATR TP disabled

// ==========================
// Inputs - ATR based SL/TP (optional)
// ==========================
input bool   UseATRStops          = false;  // If true, SL/TP derived from ATR
input int    ATRPeriod            = 14;
input double ATR_SL_Multiplier    = 2.0;
input double ATR_TP_Multiplier    = 3.0;

// ==========================
// Inputs - Trailing / Breakeven / Partial Close
// ==========================
input bool   UseTrailingStop      = true;
input int    TrailingStartPips    = 20;
input int    TrailingStepPips     = 5;
input bool   UseATRTrailing       = false;
input double ATR_Trail_Multiplier = 1.5;

input bool   UseBreakEven         = true;
input int    BreakEvenTriggerPips = 15;
input int    BreakEvenOffsetPips  = 2;

input bool   UsePartialClose      = false;
input int    PartialCloseTriggerPips = 20;
input double PartialClosePortion     = 0.50; // 0.50 = close 50% once

// ==========================
// Inputs - Filters
// ==========================
input int    MaxSpreadPoints      = 30;   // Prevent entries when spread too large (points)
input int    SlippagePoints       = 10;   // OrderSend slippage in points

input bool   UseTimeFilter        = false;
input int    TradeStartHour       = 8;    // broker time
input int    TradeEndHour         = 22;

// ==========================
// Inputs - Misc
// ==========================
input int    MagicBase            = 123456;
input string TradeComment         = "MultiRequestEA";

// ==========================
// Globals
// ==========================
datetime g_lastBuyBarTime = 0;
datetime g_lastSellBarTime = 0;
int      g_pips2points = 1;
int      g_magicNumber = 0;

// --------------------------
// Utility Functions
// --------------------------
int PipsToPoints(int pips)
{
   return pips * g_pips2points;
}

double PointsFromPips(int pips)
{
   return PipsToPoints(pips) * Point;
}

int ComputePipsToPoints()
{
   int digits = (int)MarketInfo(Symbol(), MODE_DIGITS);
   if (digits == 3 || digits == 5) return 10; else return 1;
}

int ComputeMagic()
{
   // Build a simple symbol hash to differentiate across symbols/timeframes
   string sym = Symbol();
   int    sum = 0;
   for (int i = 0; i < StringLen(sym); i++) sum += StringGetChar(sym, i);
   return MagicBase + (Period() * 10) + (sum % 997);
}

double NormalizePrice(double price)
{
   return NormalizeDouble(price, (int)MarketInfo(Symbol(), MODE_DIGITS));
}

bool IsSpreadOk()
{
   int spreadPoints = (int)MarketInfo(Symbol(), MODE_SPREAD);
   return (spreadPoints <= MaxSpreadPoints);
}

bool IsTradingTime()
{
   if (!UseTimeFilter) return true;
   int h = TimeHour(TimeCurrent());
   if (TradeStartHour <= TradeEndHour)
      return (h >= TradeStartHour && h < TradeEndHour);
   // Window spans midnight
   return (h >= TradeStartHour || h < TradeEndHour);
}

int StopLevelPoints()
{
   return (int)MarketInfo(Symbol(), MODE_STOPLEVEL);
}

int FreezeLevelPoints()
{
   return (int)MarketInfo(Symbol(), MODE_FREEZELEVEL);
}

int MinStopDistancePoints()
{
   int a = StopLevelPoints();
   int b = FreezeLevelPoints();
   return (a > b) ? a : b;
}

// Calculate value per 1 point per 1 lot in account currency
double ValuePerPointPerLot()
{
   double tickValue = MarketInfo(Symbol(), MODE_TICKVALUE);
   double tickSize  = MarketInfo(Symbol(), MODE_TICKSIZE);
   if (tickSize <= 0.0) return 0.0;
   // Value per point = tickValue * (Point / tickSize)
   return tickValue * (Point / tickSize);
}

// Round lot size to broker step/limits
double NormalizeLot(double lots)
{
   double minLot  = MarketInfo(Symbol(), MODE_MINLOT);
   double maxLot  = MarketInfo(Symbol(), MODE_MAXLOT);
   double lotStep = MarketInfo(Symbol(), MODE_LOTSTEP);
   if (lots < minLot) lots = minLot;
   if (lots > maxLot) lots = maxLot;
   if (lotStep > 0) lots = MathFloor(lots / lotStep + 0.0000001) * lotStep;
   return NormalizeDouble(lots, 2);
}

// Count open orders for this symbol and our magic
int CountOpenTrades()
{
   int count = 0;
   for (int i = 0; i < OrdersTotal(); i++)
   {
      if (!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if (OrderSymbol() != Symbol()) continue;
      if (OrderMagicNumber() != g_magicNumber) continue;
      if (OrderType() == OP_BUY || OrderType() == OP_SELL) count++;
   }
   return count;
}

// Count open orders for a specific direction
int CountOpenTradesByType(int orderType)
{
   int count = 0;
   for (int i = 0; i < OrdersTotal(); i++)
   {
      if (!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if (OrderSymbol() != Symbol()) continue;
      if (OrderMagicNumber() != g_magicNumber) continue;
      if (OrderType() == orderType) count++;
   }
   return count;
}

// Indicator helpers
bool GetMACross(bool &crossUp, bool &crossDown)
{
   crossUp = false; crossDown = false;
   if (!UseMACrossover) return false;
   if (FastMAPeriod <= 0 || SlowMAPeriod <= 0 || FastMAPeriod >= SlowMAPeriod) return false;

   double maFast0 = iMA(NULL, 0, FastMAPeriod, 0, MAMethod, MAPrice, 0);
   double maFast1 = iMA(NULL, 0, FastMAPeriod, 0, MAMethod, MAPrice, 1);
   double maSlow0 = iMA(NULL, 0, SlowMAPeriod, 0, MAMethod, MAPrice, 0);
   double maSlow1 = iMA(NULL, 0, SlowMAPeriod, 0, MAMethod, MAPrice, 1);

   if (maFast1 < maSlow1 && maFast0 > maSlow0) crossUp = true;
   if (maFast1 > maSlow1 && maFast0 < maSlow0) crossDown = true;
   return true;
}

bool PassesRSIFilterForBuy()
{
   if (!UseRSIFilter) return true;
   double rsi = iRSI(NULL, 0, RSIPeriod, PRICE_CLOSE, 0);
   return (rsi >= RSI_BuyLevel);
}

bool PassesRSIFilterForSell()
{
   if (!UseRSIFilter) return true;
   double rsi = iRSI(NULL, 0, RSIPeriod, PRICE_CLOSE, 0);
   return (rsi <= RSI_SellLevel);
}

bool PassesADXFilterForBuy()
{
   if (!UseADXFilter) return true;
   double adx  = iADX(NULL, 0, ADXPeriod, PRICE_CLOSE, MODE_MAIN, 0);
   double dip  = iADX(NULL, 0, ADXPeriod, PRICE_CLOSE, MODE_PLUSDI, 0);
   double dim  = iADX(NULL, 0, ADXPeriod, PRICE_CLOSE, MODE_MINUSDI, 0);
   return (adx >= ADXMinStrength && dip > dim);
}

bool PassesADXFilterForSell()
{
   if (!UseADXFilter) return true;
   double adx  = iADX(NULL, 0, ADXPeriod, PRICE_CLOSE, MODE_MAIN, 0);
   double dip  = iADX(NULL, 0, ADXPeriod, PRICE_CLOSE, MODE_PLUSDI, 0);
   double dim  = iADX(NULL, 0, ADXPeriod, PRICE_CLOSE, MODE_MINUSDI, 0);
   return (adx >= ADXMinStrength && dim > dip);
}

// ATR helper
double GetATR(int period)
{
   return iATR(NULL, 0, period, 0);
}

// Compute SL/TP distances in points for desired direction
void ComputeStopsPoints(int direction, int &slPoints, int &tpPoints)
{
   slPoints = 0; tpPoints = 0;
   if (UseATRStops)
   {
      double atr = GetATR(ATRPeriod);
      int atrPoints = (int)MathRound(atr / Point);
      if (UseStopLoss) slPoints = (int)MathMax(MinStopDistancePoints(), MathRound(atrPoints * ATR_SL_Multiplier));
      if (UseTakeProfit) tpPoints = (int)MathRound(atrPoints * ATR_TP_Multiplier);
   }
   else
   {
      if (UseStopLoss) slPoints = MathMax(MinStopDistancePoints(), PipsToPoints(StopLossPips));
      if (UseTakeProfit) tpPoints = PipsToPoints(TakeProfitPips);
   }
}

// Calculate lot size based on risk settings and SL distance
double CalculateLotForSLPoints(int slPoints)
{
   if (!UseRiskPercent) return NormalizeLot(FixedLot);
   if (slPoints <= 0) return NormalizeLot(FixedLot); // fallback when no SL

   double riskMoney = AccountBalance() * (RiskPercent / 100.0);
   double valuePerPointPerLot = ValuePerPointPerLot();
   if (valuePerPointPerLot <= 0.0) return NormalizeLot(FixedLot);

   double riskPerLot = slPoints * valuePerPointPerLot;
   if (riskPerLot <= 0.0) return NormalizeLot(FixedLot);

   double lots = riskMoney / riskPerLot;
   return NormalizeLot(lots);
}

bool TradeAllowedNow()
{
   if (!IsTradeAllowed()) return false;
   if (!IsTradingTime()) return false;
   if (!IsSpreadOk()) return false;
   return true;
}

// Prevent repeated trading on same bar if enabled
bool CanTradeThisBar(int direction)
{
   if (!OneTradePerBar) return true;
   datetime currentBarTime = iTime(NULL, 0, 0);
   if (direction == OP_BUY)
   {
      if (g_lastBuyBarTime == currentBarTime) return false;
   }
   else if (direction == OP_SELL)
   {
      if (g_lastSellBarTime == currentBarTime) return false;
   }
   return true;
}

void MarkTradedThisBar(int direction)
{
   if (!OneTradePerBar) return;
   datetime currentBarTime = iTime(NULL, 0, 0);
   if (direction == OP_BUY) g_lastBuyBarTime = currentBarTime; else g_lastSellBarTime = currentBarTime;
}

bool OpenMarketOrder(int direction)
{
   if (CountOpenTrades() >= MaxOpenTradesPerSymbol) return false;
   if (!CanTradeThisBar(direction)) return false;

   int slPoints = 0, tpPoints = 0;
   ComputeStopsPoints(direction, slPoints, tpPoints);
   double lots = CalculateLotForSLPoints(slPoints);

   RefreshRates();
   double ask = MarketInfo(Symbol(), MODE_ASK);
   double bid = MarketInfo(Symbol(), MODE_BID);

   double price = (direction == OP_BUY) ? ask : bid;

   double sl = 0.0, tp = 0.0;
   if (UseStopLoss && slPoints > 0)
   {
      if (direction == OP_BUY) sl = price - slPoints * Point; else sl = price + slPoints * Point;
      sl = NormalizePrice(sl);
   }
   if (UseTakeProfit && tpPoints > 0)
   {
      if (direction == OP_BUY) tp = price + tpPoints * Point; else tp = price - tpPoints * Point;
      tp = NormalizePrice(tp);
   }

   int ticket = OrderSend(Symbol(), direction, lots, NormalizePrice(price), SlippagePoints, sl, tp, TradeComment, g_magicNumber, 0, clrNONE);
   if (ticket > 0)
   {
      MarkTradedThisBar(direction);
      return true;
   }
   return false;
}

// Manage open trades: trailing, breakeven, partial close
void ManageOpenTrades()
{
   for (int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if (!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if (OrderSymbol() != Symbol()) continue;
      if (OrderMagicNumber() != g_magicNumber) continue;
      if (OrderType() != OP_BUY && OrderType() != OP_SELL) continue;

      RefreshRates();
      int    type      = OrderType();
      double openPrice = OrderOpenPrice();
      double sl        = OrderStopLoss();
      double tp        = OrderTakeProfit();
      double lots      = OrderLots();

      // Compute current profit in pips
      double profitPoints = 0.0;
      if (type == OP_BUY) profitPoints = (Bid - openPrice) / Point; else profitPoints = (openPrice - Ask) / Point;
      double profitPips = profitPoints / g_pips2points;

      // Breakeven
      if (UseBreakEven && BreakEvenTriggerPips > 0 && profitPips >= BreakEvenTriggerPips)
      {
         double bePrice = openPrice;
         if (type == OP_BUY) bePrice = openPrice + PointsFromPips(BreakEvenOffsetPips); else bePrice = openPrice - PointsFromPips(BreakEvenOffsetPips);
         bePrice = NormalizePrice(bePrice);
         bool needModify = false;
         if (type == OP_BUY)
         {
            if (sl <= 0 || bePrice > sl) { sl = bePrice; needModify = true; }
         }
         else
         {
            if (sl <= 0 || bePrice < sl) { sl = bePrice; needModify = true; }
         }
         if (needModify)
         {
            OrderModify(OrderTicket(), OrderOpenPrice(), sl, tp, 0, clrNONE);
         }
      }

      // Trailing stop
      if (UseTrailingStop)
      {
         int trailPoints = 0;
         if (UseATRTrailing)
         {
            double atr = GetATR(ATRPeriod);
            int atrPoints = (int)MathRound(atr / Point);
            trailPoints = (int)MathRound(atrPoints * ATR_Trail_Multiplier);
         }
         else
         {
            trailPoints = PipsToPoints(TrailingStepPips);
         }

         int startPoints = PipsToPoints(TrailingStartPips);
         if (trailPoints > 0 && startPoints > 0)
         {
            if (type == OP_BUY)
            {
               double newSL = Bid - trailPoints * Point;
               double triggerPrice = openPrice + startPoints * Point;
               if (Bid > triggerPrice)
               {
                  if (sl <= 0 || newSL > sl)
                     OrderModify(OrderTicket(), OrderOpenPrice(), NormalizePrice(newSL), tp, 0, clrNONE);
               }
            }
            else // OP_SELL
            {
               double newSL = Ask + trailPoints * Point;
               double triggerPrice = openPrice - startPoints * Point;
               if (Ask < triggerPrice)
               {
                  if (sl <= 0 || newSL < sl)
                     OrderModify(OrderTicket(), OrderOpenPrice(), NormalizePrice(newSL), tp, 0, clrNONE);
               }
            }
         }
      }

      // Partial close once
      if (UsePartialClose && PartialClosePortion > 0.0 && PartialClosePortion < 1.0 && PartialCloseTriggerPips > 0)
      {
         string gvKey = StringFormat("PC_%d", OrderTicket());
         if (GlobalVariableCheck(gvKey) == false)
         {
            if (profitPips >= PartialCloseTriggerPips)
            {
               double portionLots = lots * PartialClosePortion;
               portionLots = NormalizeLot(portionLots);
               if (portionLots >= MarketInfo(Symbol(), MODE_MINLOT) && portionLots < lots)
               {
                  double closePrice = (type == OP_BUY) ? Bid : Ask;
                  if (OrderClose(OrderTicket(), portionLots, NormalizePrice(closePrice), SlippagePoints, clrNONE))
                  {
                     GlobalVariableSet(gvKey, TimeCurrent());
                  }
               }
            }
         }
      }
   }
}

// Entry evaluation
void EvaluateEntries()
{
   if (!TradeAllowedNow()) return;

   bool crossUp = false, crossDown = false;
   bool haveMA = GetMACross(crossUp, crossDown);

   bool canBuy  = AllowBuy;
   bool canSell = AllowSell;

   // If MA crossover used, require it for direction; otherwise allow both
   if (UseMACrossover && haveMA)
   {
      canBuy  = canBuy  && crossUp;
      canSell = canSell && crossDown;
   }

   // Apply filters
   if (canBuy)
   {
      canBuy = PassesRSIFilterForBuy() && PassesADXFilterForBuy();
   }
   if (canSell)
   {
      canSell = PassesRSIFilterForSell() && PassesADXFilterForSell();
   }

   // Open orders if allowed
   if (canBuy)  OpenMarketOrder(OP_BUY);
   if (canSell) OpenMarketOrder(OP_SELL);
}

// ==========================
// Standard EA Functions
// ==========================
int OnInit()
{
   g_pips2points = ComputePipsToPoints();
   g_magicNumber = ComputeMagic();
   return(INIT_SUCCEEDED);
}

void OnDeinit()
{
}

void OnTick()
{
   ManageOpenTrades();
   EvaluateEntries();
}
