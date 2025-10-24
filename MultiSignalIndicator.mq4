//+------------------------------------------------------------------+
//|                                        MultiSignalIndicator.mq4 |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property strict
#property indicator_separate_window
#property indicator_buffers 3
#property indicator_plots   3

//--- plot signals
#property indicator_label1  "خرید"
#property indicator_type1   DRAW_ARROW
#property indicator_color1  clrLime
#property indicator_style1  STYLE_SOLID
#property indicator_width1  3

#property indicator_label2  "فروش"
#property indicator_type2   DRAW_ARROW
#property indicator_color2  clrRed
#property indicator_style2  STYLE_SOLID
#property indicator_width2  3

#property indicator_label3  "قدرت سیگنال"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrYellow
#property indicator_style3  STYLE_SOLID
#property indicator_width3  2

//--- Input parameters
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

input string Signal_Settings = "========== تنظیمات سیگنال ==========";
input int MinSignalsForAlert = 2;              // حداقل سیگنال برای هشدار
input bool ShowArrows = true;                  // نمایش فلش‌ها
input bool SendAlerts = true;                  // ارسال هشدار

//--- indicator buffers
double BuySignalBuffer[];
double SellSignalBuffer[];
double SignalStrengthBuffer[];

//--- Global variables
int totalActiveIndicators;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
   //--- indicator buffers mapping
   SetIndexBuffer(0, BuySignalBuffer);
   SetIndexBuffer(1, SellSignalBuffer);
   SetIndexBuffer(2, SignalStrengthBuffer);
   
   //--- set arrow codes
   SetIndexArrow(0, 233); // فلش بالا برای خرید
   SetIndexArrow(1, 234); // فلش پایین برای فروش
   
   //--- set empty values
   SetIndexEmptyValue(0, EMPTY_VALUE);
   SetIndexEmptyValue(1, EMPTY_VALUE);
   SetIndexEmptyValue(2, EMPTY_VALUE);
   
   //--- set indicator labels
   SetIndexLabel(0, "سیگنال خرید");
   SetIndexLabel(1, "سیگنال فروش");
   SetIndexLabel(2, "قدرت سیگنال");
   
   //--- count active indicators
   totalActiveIndicators = 0;
   if(UseMACD) totalActiveIndicators++;
   if(UseRSI) totalActiveIndicators++;
   if(UseMA) totalActiveIndicators++;
   
   //--- set indicator name
   IndicatorShortName("MultiSignal (" + IntegerToString(totalActiveIndicators) + " اندیکاتور)");
   
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   int limit = rates_total - prev_calculated;
   if(prev_calculated > 0) limit++;
   
   for(int i = limit - 1; i >= 0; i--)
   {
      // Initialize buffers
      BuySignalBuffer[i] = EMPTY_VALUE;
      SellSignalBuffer[i] = EMPTY_VALUE;
      SignalStrengthBuffer[i] = 0;
      
      // Calculate signals
      int buySignals = 0;
      int sellSignals = 0;
      
      // MACD Signal
      if(UseMACD)
      {
         if(CalculateMACDSignal(i) == 1) buySignals++;
         else if(CalculateMACDSignal(i) == -1) sellSignals++;
      }
      
      // RSI Signal
      if(UseRSI)
      {
         if(CalculateRSISignal(i) == 1) buySignals++;
         else if(CalculateRSISignal(i) == -1) sellSignals++;
      }
      
      // MA Signal
      if(UseMA)
      {
         if(CalculateMASignal(i) == 1) buySignals++;
         else if(CalculateMASignal(i) == -1) sellSignals++;
      }
      
      // Set signal strength
      SignalStrengthBuffer[i] = (buySignals - sellSignals) * 100.0 / totalActiveIndicators;
      
      // Set arrows for strong signals
      if(ShowArrows && buySignals >= MinSignalsForAlert)
      {
         BuySignalBuffer[i] = low[i] - 20 * Point;
         
         // Send alert for new signals
         if(SendAlerts && i == 0)
         {
            Alert("سیگنال خرید قوی - ", Symbol(), " - ", buySignals, " از ", totalActiveIndicators, " سیگنال");
         }
      }
      
      if(ShowArrows && sellSignals >= MinSignalsForAlert)
      {
         SellSignalBuffer[i] = high[i] + 20 * Point;
         
         // Send alert for new signals
         if(SendAlerts && i == 0)
         {
            Alert("سیگنال فروش قوی - ", Symbol(), " - ", sellSignals, " از ", totalActiveIndicators, " سیگنال");
         }
      }
   }
   
   return(rates_total);
}

//+------------------------------------------------------------------+
//| محاسبه سیگنال MACD                                               |
//+------------------------------------------------------------------+
int CalculateMACDSignal(int shift)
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
//| محاسبه سیگنال RSI                                                |
//+------------------------------------------------------------------+
int CalculateRSISignal(int shift)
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
//| محاسبه سیگنال میانگین متحرک                                       |
//+------------------------------------------------------------------+
int CalculateMASignal(int shift)
{
   if(!UseMA) return 0;
   
   double ma_0 = iMA(Symbol(), 0, MA_Period, 0, MA_Method, PRICE_CLOSE, shift);
   double ma_1 = iMA(Symbol(), 0, MA_Period, 0, MA_Method, PRICE_CLOSE, shift + 1);
   double close_0 = iClose(Symbol(), 0, shift);
   double close_1 = iClose(Symbol(), 0, shift + 1);
   
   // قیمت از پایین MA عبور کرد - سیگنال خرید
   if(close_1 <= ma_1 && close_0 > ma_0)
      return 1;
   
   // قیمت از بالای MA عبور کرد - سیگنال فروش
   if(close_1 >= ma_1 && close_0 < ma_0)
      return -1;
   
   return 0;
}