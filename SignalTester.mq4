//+------------------------------------------------------------------+
//|                                              SignalTester.mq4   |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property strict
#property script_show_inputs

//--- Input parameters
input string Test_Settings = "========== تنظیمات تست ==========";
input int TestBars = 100;                     // تعداد کندل برای تست
input bool ShowDetails = true;                 // نمایش جزئیات

input string MACD_Settings = "========== تنظیمات MACD ==========";
input bool UseMACD = true;                     // استفاده از سیگنال MACD
input int MACD_FastEMA = 12;                   // EMA سریع MACD
input int MACD_SlowEMA = 26;                   // EMA کند MACD
input int MACD_SignalSMA = 9;                  // SMA سیگنال MACD

input string RSI_Settings = "========== تنظیمات RSI ==========";
input bool UseRSI = true;                      // استفاده از سیگنال RSI
input int RSI_Period = 14;                     // دوره RSI
input double RSI_Overbought = 70;              // سطح فروش بیش از حد RSI
input double RSI_Oversold = 30;                // سطح خرید بیش از حد RSI

input string MA_Settings = "========== تنظیمات میانگین متحرک ==========";
input bool UseMA = true;                       // استفاده از سیگنال MA
input int MA_Period = 50;                      // دوره میانگین متحرک
input ENUM_MA_METHOD MA_Method = MODE_SMA;     // روش محاسبه MA

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
   Print("=== شروع تست سیگنال‌های MultiSignal ===");
   Print("تعداد کندل‌های تست: ", TestBars);
   Print("نماد: ", Symbol());
   Print("تایم فریم: ", Period());
   
   int totalBuySignals = 0;
   int totalSellSignals = 0;
   int macdBuySignals = 0;
   int macdSellSignals = 0;
   int rsiBuySignals = 0;
   int rsiSellSignals = 0;
   int maBuySignals = 0;
   int maSellSignals = 0;
   
   for(int i = TestBars; i >= 1; i--)
   {
      bool buySignal = false;
      bool sellSignal = false;
      int currentBuySignals = 0;
      int currentSellSignals = 0;
      
      // تست سیگنال MACD
      if(UseMACD)
      {
         int macdSignal = TestMACDSignal(i);
         if(macdSignal == 1)
         {
            macdBuySignals++;
            currentBuySignals++;
            if(ShowDetails) Print("کندل ", i, ": سیگنال خرید MACD");
         }
         else if(macdSignal == -1)
         {
            macdSellSignals++;
            currentSellSignals++;
            if(ShowDetails) Print("کندل ", i, ": سیگنال فروش MACD");
         }
      }
      
      // تست سیگنال RSI
      if(UseRSI)
      {
         int rsiSignal = TestRSISignal(i);
         if(rsiSignal == 1)
         {
            rsiBuySignals++;
            currentBuySignals++;
            if(ShowDetails) Print("کندل ", i, ": سیگنال خرید RSI");
         }
         else if(rsiSignal == -1)
         {
            rsiSellSignals++;
            currentSellSignals++;
            if(ShowDetails) Print("کندل ", i, ": سیگنال فروش RSI");
         }
      }
      
      // تست سیگنال MA
      if(UseMA)
      {
         int maSignal = TestMASignal(i);
         if(maSignal == 1)
         {
            maBuySignals++;
            currentBuySignals++;
            if(ShowDetails) Print("کندل ", i, ": سیگنال خرید MA");
         }
         else if(maSignal == -1)
         {
            maSellSignals++;
            currentSellSignals++;
            if(ShowDetails) Print("کندل ", i, ": سیگنال فروش MA");
         }
      }
      
      // بررسی سیگنال‌های تلفیقی
      if(currentBuySignals >= 2)
      {
         totalBuySignals++;
         if(ShowDetails) Print("*** کندل ", i, ": سیگنال خرید قوی (", currentBuySignals, " سیگنال) ***");
      }
      
      if(currentSellSignals >= 2)
      {
         totalSellSignals++;
         if(ShowDetails) Print("*** کندل ", i, ": سیگنال فروش قوی (", currentSellSignals, " سیگنال) ***");
      }
   }
   
   // نمایش خلاصه نتایج
   Print("\n=== خلاصه نتایج تست ===");
   Print("تعداد کل کندل‌های بررسی شده: ", TestBars);
   Print("\n--- سیگنال‌های تک‌گانه ---");
   if(UseMACD) Print("MACD - خرید: ", macdBuySignals, " | فروش: ", macdSellSignals);
   if(UseRSI) Print("RSI - خرید: ", rsiBuySignals, " | فروش: ", rsiSellSignals);
   if(UseMA) Print("MA - خرید: ", maBuySignals, " | فروش: ", maSellSignals);
   
   Print("\n--- سیگنال‌های تلفیقی (حداقل 2 سیگنال) ---");
   Print("سیگنال‌های خرید قوی: ", totalBuySignals);
   Print("سیگنال‌های فروش قوی: ", totalSellSignals);
   
   Print("\n--- آمار درصدی ---");
   Print("درصد کندل‌های دارای سیگنال خرید قوی: ", DoubleToStr((double)totalBuySignals/TestBars*100, 2), "%");
   Print("درصد کندل‌های دارای سیگنال فروش قوی: ", DoubleToStr((double)totalSellSignals/TestBars*100, 2), "%");
   
   Print("\n=== پایان تست ===");
}

//+------------------------------------------------------------------+
//| تست سیگنال MACD                                                 |
//+------------------------------------------------------------------+
int TestMACDSignal(int shift)
{
   if(!UseMACD) return 0;
   
   double macd_main_0 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, PRICE_CLOSE, MODE_MAIN, shift);
   double macd_main_1 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, PRICE_CLOSE, MODE_MAIN, shift + 1);
   double macd_signal_0 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, PRICE_CLOSE, MODE_SIGNAL, shift);
   double macd_signal_1 = iMACD(Symbol(), 0, MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, PRICE_CLOSE, MODE_SIGNAL, shift + 1);
   
   // تقاطع صعودی - سیگنال خرید
   if(macd_main_1 <= macd_signal_1 && macd_main_0 > macd_signal_0)
      return 1;
   
   // تقاطع نزولی - سیگنال فروش
   if(macd_main_1 >= macd_signal_1 && macd_main_0 < macd_signal_0)
      return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| تست سیگنال RSI                                                  |
//+------------------------------------------------------------------+
int TestRSISignal(int shift)
{
   if(!UseRSI) return 0;
   
   double rsi_0 = iRSI(Symbol(), 0, RSI_Period, PRICE_CLOSE, shift);
   double rsi_1 = iRSI(Symbol(), 0, RSI_Period, PRICE_CLOSE, shift + 1);
   
   // خروج از ناحیه فروش بیش از حد - سیگنال خرید
   if(rsi_1 <= RSI_Oversold && rsi_0 > RSI_Oversold)
      return 1;
   
   // خروج از ناحیه خرید بیش از حد - سیگنال فروش
   if(rsi_1 >= RSI_Overbought && rsi_0 < RSI_Overbought)
      return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| تست سیگنال میانگین متحرک                                         |
//+------------------------------------------------------------------+
int TestMASignal(int shift)
{
   if(!UseMA) return 0;
   
   double ma_0 = iMA(Symbol(), 0, MA_Period, 0, MA_Method, PRICE_CLOSE, shift);
   double ma_1 = iMA(Symbol(), 0, MA_Period, 0, MA_Method, PRICE_CLOSE, shift + 1);
   double close_0 = Close[shift];
   double close_1 = Close[shift + 1];
   
   // قیمت از پایین MA عبور کرد - سیگنال خرید
   if(close_1 <= ma_1 && close_0 > ma_0)
      return 1;
   
   // قیمت از بالای MA عبور کرد - سیگنال فروش
   if(close_1 >= ma_1 && close_0 < ma_0)
      return -1;
   
   return 0;
}