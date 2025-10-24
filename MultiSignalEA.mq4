//+------------------------------------------------------------------+
//|                                              MultiSignalEA.mq4  |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property strict

//--- Input parameters
input string EA_Settings = "========== تنظیمات کلی EA ==========";
input double LotSize = 0.1;                    // اندازه لات
input int MagicNumber = 12345;                 // شماره جادویی
input int Slippage = 3;                        // لغزش
input bool UseStopLoss = true;                 // استفاده از استاپ لاس
input double StopLossPips = 50;                // استاپ لاس (پیپ)
input bool UseTakeProfit = true;               // استفاده از تیک پرافیت
input double TakeProfitPips = 100;             // تیک پرافیت (پیپ)

input string MACD_Settings = "========== تنظیمات MACD ==========";
input bool UseMACD = true;                     // استفاده از سیگنال MACD
input int MACD_FastEMA = 12;                   // EMA سریع MACD
input int MACD_SlowEMA = 26;                   // EMA کند MACD
input int MACD_SignalSMA = 9;                  // SMA سیگنال MACD
input ENUM_APPLIED_PRICE MACD_Price = PRICE_CLOSE; // قیمت کاربردی MACD

input string RSI_Settings = "========== تنظیمات RSI ==========";
input bool UseRSI = true;                      // استفاده از سیگنال RSI
input int RSI_Period = 14;                     // دوره RSI
input ENUM_APPLIED_PRICE RSI_Price = PRICE_CLOSE; // قیمت کاربردی RSI
input double RSI_Overbought = 70;              // سطح فروش بیش از حد RSI
input double RSI_Oversold = 30;                // سطح خرید بیش از حد RSI

input string MA_Settings = "========== تنظیمات میانگین متحرک ==========";
input bool UseMA = true;                       // استفاده از سیگنال MA
input int MA_Period = 50;                      // دوره میانگین متحرک
input int MA_Shift = 0;                        // جابجایی MA
input ENUM_MA_METHOD MA_Method = MODE_SMA;     // روش محاسبه MA
input ENUM_APPLIED_PRICE MA_Price = PRICE_CLOSE; // قیمت کاربردی MA

input string Signal_Settings = "========== تنظیمات سیگنال ==========";
input int MinSignalsForEntry = 2;              // حداقل سیگنال برای ورود
input bool RequireAllSignals = false;          // نیاز به همه سیگنال‌ها
input int SignalValidityBars = 3;              // اعتبار سیگنال (کندل)

input string Risk_Settings = "========== مدیریت ریسک ==========";
input double MaxRiskPercent = 2.0;             // حداکثر ریسک درصدی
input int MaxOpenTrades = 3;                   // حداکثر معاملات باز
input double MaxDailyLoss = 100.0;             // حداکثر ضرر روزانه
input bool UseTrailingStop = true;             // استفاده از استاپ دنباله‌دار
input double TrailingStopPips = 30;            // استاپ دنباله‌دار (پیپ)

//--- Global variables
double dailyStartBalance;
datetime lastTradeTime;
int totalSignals;
bool macdBuySignal, macdSellSignal;
bool rsiBuySignal, rsiSellSignal;
bool maBuySignal, maSellSignal;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   Print("=== MultiSignal EA شروع شد ===");
   Print("تنظیمات:");
   Print("- اندازه لات: ", LotSize);
   Print("- حداقل سیگنال برای ورود: ", MinSignalsForEntry);
   Print("- استفاده از MACD: ", UseMACD);
   Print("- استفاده از RSI: ", UseRSI);
   Print("- استفاده از MA: ", UseMA);
   
   dailyStartBalance = AccountBalance();
   lastTradeTime = 0;
   
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   Print("=== MultiSignal EA متوقف شد ===");
   Print("دلیل: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // بررسی شرایط کلی
   if(!IsTradeAllowed()) return;
   if(!CheckRiskManagement()) return;
   
   // تحلیل سیگنال‌ها
   AnalyzeSignals();
   
   // بررسی شرایط ورود
   CheckEntryConditions();
   
   // مدیریت معاملات باز
   ManageOpenTrades();
}

//+------------------------------------------------------------------+
//| تحلیل تمام سیگنال‌ها                                              |
//+------------------------------------------------------------------+
void AnalyzeSignals()
{
   // ریست سیگنال‌ها
   macdBuySignal = false; macdSellSignal = false;
   rsiBuySignal = false; rsiSellSignal = false;
   maBuySignal = false; maSellSignal = false;
   totalSignals = 0;
   
   // تحلیل MACD
   if(UseMACD)
   {
      AnalyzeMACDSignal();
   }
   
   // تحلیل RSI
   if(UseRSI)
   {
      AnalyzeRSISignal();
   }
   
   // تحلیل میانگین متحرک
   if(UseMA)
   {
      AnalyzeMASignal();
   }
}

//+------------------------------------------------------------------+
//| تحلیل سیگنال MACD                                                |
//+------------------------------------------------------------------+
void AnalyzeMACDSignal()
{
   double macd_main_0 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, MACD_Price, MODE_MAIN, 0);
   double macd_main_1 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, MACD_Price, MODE_MAIN, 1);
   double macd_signal_0 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, MACD_Price, MODE_SIGNAL, 0);
   double macd_signal_1 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, MACD_Price, MODE_SIGNAL, 1);
   
   // سیگنال خرید MACD: تقاطع صعودی
   if(macd_main_1 <= macd_signal_1 && macd_main_0 > macd_signal_0)
   {
      macdBuySignal = true;
      totalSignals++;
      Print("سیگنال خرید MACD تشخیص داده شد");
   }
   
   // سیگنال فروش MACD: تقاطع نزولی
   if(macd_main_1 >= macd_signal_1 && macd_main_0 < macd_signal_0)
   {
      macdSellSignal = true;
      totalSignals++;
      Print("سیگنال فروش MACD تشخیص داده شد");
   }
}

//+------------------------------------------------------------------+
//| تحلیل سیگنال RSI                                                 |
//+------------------------------------------------------------------+
void AnalyzeRSISignal()
{
   double rsi_0 = iRSI(Symbol(), 0, RSI_Period, RSI_Price, 0);
   double rsi_1 = iRSI(Symbol(), 0, RSI_Period, RSI_Price, 1);
   
   // سیگنال خرید RSI: خروج از ناحیه فروش بیش از حد
   if(rsi_1 <= RSI_Oversold && rsi_0 > RSI_Oversold)
   {
      rsiBuySignal = true;
      totalSignals++;
      Print("سیگنال خرید RSI تشخیص داده شد - RSI: ", DoubleToStr(rsi_0, 2));
   }
   
   // سیگنال فروش RSI: خروج از ناحیه خرید بیش از حد
   if(rsi_1 >= RSI_Overbought && rsi_0 < RSI_Overbought)
   {
      rsiSellSignal = true;
      totalSignals++;
      Print("سیگنال فروش RSI تشخیص داده شد - RSI: ", DoubleToStr(rsi_0, 2));
   }
}

//+------------------------------------------------------------------+
//| تحلیل سیگنال میانگین متحرک                                        |
//+------------------------------------------------------------------+
void AnalyzeMASignal()
{
   double ma_0 = iMA(Symbol(), 0, MA_Period, MA_Shift, MA_Method, MA_Price, 0);
   double close_0 = Close[0];
   double close_1 = Close[1];
   double ma_1 = iMA(Symbol(), 0, MA_Period, MA_Shift, MA_Method, MA_Price, 1);
   
   // سیگنال خرید MA: قیمت از پایین MA عبور کند
   if(close_1 <= ma_1 && close_0 > ma_0)
   {
      maBuySignal = true;
      totalSignals++;
      Print("سیگنال خرید MA تشخیص داده شد");
   }
   
   // سیگنال فروش MA: قیمت از بالای MA عبور کند
   if(close_1 >= ma_1 && close_0 < ma_0)
   {
      maSellSignal = true;
      totalSignals++;
      Print("سیگنال فروش MA تشخیص داده شد");
   }
}

//+------------------------------------------------------------------+
//| بررسی شرایط ورود                                                 |
//+------------------------------------------------------------------+
void CheckEntryConditions()
{
   int buySignals = 0;
   int sellSignals = 0;
   
   // شمارش سیگنال‌های خرید
   if(macdBuySignal) buySignals++;
   if(rsiBuySignal) buySignals++;
   if(maBuySignal) buySignals++;
   
   // شمارش سیگنال‌های فروش
   if(macdSellSignal) sellSignals++;
   if(rsiSellSignal) sellSignals++;
   if(maSellSignal) sellSignals++;
   
   // بررسی شرایط ورود خرید
   if(RequireAllSignals)
   {
      // نیاز به همه سیگنال‌ها
      int activeIndicators = 0;
      if(UseMACD) activeIndicators++;
      if(UseRSI) activeIndicators++;
      if(UseMA) activeIndicators++;
      
      if(buySignals == activeIndicators && buySignals >= MinSignalsForEntry)
      {
         OpenBuyTrade();
      }
      else if(sellSignals == activeIndicators && sellSignals >= MinSignalsForEntry)
      {
         OpenSellTrade();
      }
   }
   else
   {
      // حداقل تعداد سیگنال کافی است
      if(buySignals >= MinSignalsForEntry)
      {
         OpenBuyTrade();
      }
      else if(sellSignals >= MinSignalsForEntry)
      {
         OpenSellTrade();
      }
   }
}

//+------------------------------------------------------------------+
//| باز کردن معامله خرید                                              |
//+------------------------------------------------------------------+
void OpenBuyTrade()
{
   if(GetOpenTradesCount() >= MaxOpenTrades) return;
   if(TimeCurrent() - lastTradeTime < 60) return; // حداقل 1 دقیقه فاصله
   
   double ask = Ask;
   double sl = UseStopLoss ? ask - StopLossPips * Point * 10 : 0;
   double tp = UseTakeProfit ? ask + TakeProfitPips * Point * 10 : 0;
   
   int ticket = OrderSend(Symbol(), OP_BUY, LotSize, ask, Slippage, sl, tp, 
                         "MultiSignal Buy", MagicNumber, 0, clrGreen);
   
   if(ticket > 0)
   {
      lastTradeTime = TimeCurrent();
      Print("معامله خرید باز شد - تیکت: ", ticket, " قیمت: ", ask);
   }
   else
   {
      Print("خطا در باز کردن معامله خرید: ", GetLastError());
   }
}

//+------------------------------------------------------------------+
//| باز کردن معامله فروش                                             |
//+------------------------------------------------------------------+
void OpenSellTrade()
{
   if(GetOpenTradesCount() >= MaxOpenTrades) return;
   if(TimeCurrent() - lastTradeTime < 60) return; // حداقل 1 دقیقه فاصله
   
   double bid = Bid;
   double sl = UseStopLoss ? bid + StopLossPips * Point * 10 : 0;
   double tp = UseTakeProfit ? bid - TakeProfitPips * Point * 10 : 0;
   
   int ticket = OrderSend(Symbol(), OP_SELL, LotSize, bid, Slippage, sl, tp, 
                         "MultiSignal Sell", MagicNumber, 0, clrRed);
   
   if(ticket > 0)
   {
      lastTradeTime = TimeCurrent();
      Print("معامله فروش باز شد - تیکت: ", ticket, " قیمت: ", bid);
   }
   else
   {
      Print("خطا در باز کردن معامله فروش: ", GetLastError());
   }
}

//+------------------------------------------------------------------+
//| مدیریت معاملات باز                                               |
//+------------------------------------------------------------------+
void ManageOpenTrades()
{
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(OrderSelect(i, SELECT_BY_POS) && OrderMagicNumber() == MagicNumber)
      {
         if(UseTrailingStop)
         {
            ApplyTrailingStop(OrderTicket(), OrderType());
         }
      }
   }
}

//+------------------------------------------------------------------+
//| اعمال استاپ دنباله‌دار                                            |
//+------------------------------------------------------------------+
void ApplyTrailingStop(int ticket, int orderType)
{
   if(!OrderSelect(ticket, SELECT_BY_TICKET)) return;
   
   double newSL = 0;
   
   if(orderType == OP_BUY)
   {
      newSL = Bid - TrailingStopPips * Point * 10;
      if(newSL > OrderStopLoss() && newSL < Bid)
      {
         OrderModify(ticket, OrderOpenPrice(), newSL, OrderTakeProfit(), 0, clrBlue);
      }
   }
   else if(orderType == OP_SELL)
   {
      newSL = Ask + TrailingStopPips * Point * 10;
      if(newSL < OrderStopLoss() && newSL > Ask)
      {
         OrderModify(ticket, OrderOpenPrice(), newSL, OrderTakeProfit(), 0, clrBlue);
      }
   }
}

//+------------------------------------------------------------------+
//| بررسی مدیریت ریسک                                                |
//+------------------------------------------------------------------+
bool CheckRiskManagement()
{
   // بررسی حداکثر ضرر روزانه
   double currentBalance = AccountBalance();
   double dailyLoss = dailyStartBalance - currentBalance;
   
   if(dailyLoss >= MaxDailyLoss)
   {
      Print("حداکثر ضرر روزانه رسید: ", dailyLoss);
      return false;
   }
   
   // بررسی حداکثر معاملات باز
   if(GetOpenTradesCount() >= MaxOpenTrades)
   {
      return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| شمارش معاملات باز                                                 |
//+------------------------------------------------------------------+
int GetOpenTradesCount()
{
   int count = 0;
   for(int i = 0; i < OrdersTotal(); i++)
   {
      if(OrderSelect(i, SELECT_BY_POS) && OrderMagicNumber() == MagicNumber)
      {
         count++;
      }
   }
   return count;
}

//+------------------------------------------------------------------+
//| بررسی امکان معامله                                               |
//+------------------------------------------------------------------+
bool IsTradeAllowed()
{
   if(!IsTradeContextBusy() && IsConnected() && !IsTradeContextBusy())
   {
      return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| تابع نمایش اطلاعات روی چارت                                       |
//+------------------------------------------------------------------+
void ShowInfo()
{
   string info = "";
   info += "=== MultiSignal EA ===\n";
   info += "معاملات باز: " + IntegerToString(GetOpenTradesCount()) + "\n";
   info += "سیگنال‌های فعال: " + IntegerToString(totalSignals) + "\n";
   info += "MACD خرید: " + BoolToString(macdBuySignal) + "\n";
   info += "MACD فروش: " + BoolToString(macdSellSignal) + "\n";
   info += "RSI خرید: " + BoolToString(rsiBuySignal) + "\n";
   info += "RSI فروش: " + BoolToString(rsiSellSignal) + "\n";
   info += "MA خرید: " + BoolToString(maBuySignal) + "\n";
   info += "MA فروش: " + BoolToString(maSellSignal) + "\n";
   
   Comment(info);
}

//+------------------------------------------------------------------+
//| تبدیل bool به string                                             |
//+------------------------------------------------------------------+
string BoolToString(bool value)
{
   return value ? "بله" : "خیر";
}