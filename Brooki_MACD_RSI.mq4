//+------------------------------------------------------------------+
//|                                              Brooki_MACD_RSI.mq4 |
//|                                   Combined MACD & RSI Indicator |
//|                                                                  |
//+------------------------------------------------------------------+
#property copyright "Brooki MACD-RSI Indicator"
#property link      ""
#property version   "1.00"
#property strict
#property indicator_separate_window
#property indicator_buffers 5
#property indicator_plots   5

//--- MACD buffers
#property indicator_label1  "MACD"
#property indicator_type1   DRAW_LINE
#property indicator_color1  clrDodgerBlue
#property indicator_style1  STYLE_SOLID
#property indicator_width1  2

#property indicator_label2  "Signal"
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrRed
#property indicator_style2  STYLE_SOLID
#property indicator_width2  1

#property indicator_label3  "Histogram"
#property indicator_type3   DRAW_HISTOGRAM
#property indicator_color3  clrGray
#property indicator_style3  STYLE_SOLID
#property indicator_width3  2

//--- RSI buffers
#property indicator_label4  "RSI"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrGold
#property indicator_style4  STYLE_SOLID
#property indicator_width4  2

//--- Signal line
#property indicator_label5  "RSI Signal"
#property indicator_type5   DRAW_LINE
#property indicator_color5  clrLime
#property indicator_style5  STYLE_DOT
#property indicator_width5  1

//--- Input parameters for MACD
input int    MACD_FastEMA = 12;           // MACD Fast EMA Period
input int    MACD_SlowEMA = 26;           // MACD Slow EMA Period
input int    MACD_SignalSMA = 9;          // MACD Signal SMA Period
input ENUM_APPLIED_PRICE MACD_Price = PRICE_CLOSE;  // MACD Applied Price

//--- Input parameters for RSI
input int    RSI_Period = 14;             // RSI Period
input ENUM_APPLIED_PRICE RSI_Price = PRICE_CLOSE;   // RSI Applied Price
input int    RSI_SignalPeriod = 9;        // RSI Signal Line Period
input double RSI_Overbought = 70.0;       // RSI Overbought Level
input double RSI_Oversold = 30.0;         // RSI Oversold Level

//--- Scaling parameters
input double MACD_Scale = 100.0;          // MACD Scale Factor (for visibility)
input double RSI_Offset = 0.0;            // RSI Offset

//--- Alert parameters
input bool   EnableAlerts = true;         // Enable Alerts
input bool   AlertOnMACDCross = true;     // Alert on MACD/Signal Cross
input bool   AlertOnRSILevels = true;     // Alert on RSI Overbought/Oversold

//--- Indicator buffers
double MACDBuffer[];
double SignalBuffer[];
double HistogramBuffer[];
double RSIBuffer[];
double RSISignalBuffer[];

//--- Global variables
datetime lastAlertTime = 0;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
   //--- Set indicator buffers
   SetIndexBuffer(0, MACDBuffer);
   SetIndexBuffer(1, SignalBuffer);
   SetIndexBuffer(2, HistogramBuffer);
   SetIndexBuffer(3, RSIBuffer);
   SetIndexBuffer(4, RSISignalBuffer);
   
   //--- Set indicator styles
   SetIndexStyle(0, DRAW_LINE, STYLE_SOLID, 2, clrDodgerBlue);
   SetIndexStyle(1, DRAW_LINE, STYLE_SOLID, 1, clrRed);
   SetIndexStyle(2, DRAW_HISTOGRAM, STYLE_SOLID, 2, clrGray);
   SetIndexStyle(3, DRAW_LINE, STYLE_SOLID, 2, clrGold);
   SetIndexStyle(4, DRAW_LINE, STYLE_DOT, 1, clrLime);
   
   //--- Set indicator labels
   SetIndexLabel(0, "MACD");
   SetIndexLabel(1, "Signal");
   SetIndexLabel(2, "Histogram");
   SetIndexLabel(3, "RSI");
   SetIndexLabel(4, "RSI Signal");
   
   //--- Set indicator name
   string shortName = StringFormat("Brooki MACD(%d,%d,%d) + RSI(%d)", 
                                   MACD_FastEMA, MACD_SlowEMA, MACD_SignalSMA, RSI_Period);
   IndicatorShortName(shortName);
   
   //--- Set indicator digits
   IndicatorDigits(2);
   
   //--- Draw level lines
   IndicatorSetDouble(INDICATOR_LEVELVALUE, 0, 0.0);
   IndicatorSetDouble(INDICATOR_LEVELVALUE, 1, RSI_Overbought);
   IndicatorSetDouble(INDICATOR_LEVELVALUE, 2, RSI_Oversold);
   IndicatorSetDouble(INDICATOR_LEVELVALUE, 3, 50.0);
   
   IndicatorSetInteger(INDICATOR_LEVELS, 4);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 0, clrWhite);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 1, clrCrimson);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 2, clrLimeGreen);
   IndicatorSetInteger(INDICATOR_LEVELCOLOR, 3, clrGray);
   
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 0, STYLE_SOLID);
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 1, STYLE_DOT);
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 2, STYLE_DOT);
   IndicatorSetInteger(INDICATOR_LEVELSTYLE, 3, STYLE_DOT);
   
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
   int limit;
   
   //--- Set the starting bar for calculation
   if(prev_calculated == 0)
      limit = rates_total - 1;
   else
      limit = rates_total - prev_calculated;
   
   //--- Main calculation loop
   for(int i = limit; i >= 0; i--)
   {
      //--- Calculate MACD
      double fastEMA = iMA(NULL, 0, MACD_FastEMA, 0, MODE_EMA, MACD_Price, i);
      double slowEMA = iMA(NULL, 0, MACD_SlowEMA, 0, MODE_EMA, MACD_Price, i);
      MACDBuffer[i] = (fastEMA - slowEMA) * MACD_Scale;
      
      //--- Calculate Signal Line for MACD
      double signalSum = 0.0;
      for(int j = 0; j < MACD_SignalSMA; j++)
      {
         if(i + j < rates_total)
         {
            double fEMA = iMA(NULL, 0, MACD_FastEMA, 0, MODE_EMA, MACD_Price, i + j);
            double sEMA = iMA(NULL, 0, MACD_SlowEMA, 0, MODE_EMA, MACD_Price, i + j);
            signalSum += (fEMA - sEMA) * MACD_Scale;
         }
      }
      SignalBuffer[i] = signalSum / MACD_SignalSMA;
      
      //--- Calculate Histogram
      HistogramBuffer[i] = MACDBuffer[i] - SignalBuffer[i];
      
      //--- Calculate RSI
      RSIBuffer[i] = iRSI(NULL, 0, RSI_Period, RSI_Price, i) + RSI_Offset;
      
      //--- Calculate RSI Signal Line (SMA of RSI)
      double rsiSum = 0.0;
      for(int j = 0; j < RSI_SignalPeriod; j++)
      {
         if(i + j < rates_total)
            rsiSum += iRSI(NULL, 0, RSI_Period, RSI_Price, i + j);
      }
      RSISignalBuffer[i] = (rsiSum / RSI_SignalPeriod) + RSI_Offset;
   }
   
   //--- Check for alerts on the most recent bar
   if(EnableAlerts && prev_calculated > 0)
   {
      CheckAlerts();
   }
   
   //--- Return value of prev_calculated for next call
   return(rates_total);
}

//+------------------------------------------------------------------+
//| Check for alert conditions                                       |
//+------------------------------------------------------------------+
void CheckAlerts()
{
   //--- Prevent multiple alerts on the same bar
   if(Time[0] == lastAlertTime)
      return;
   
   //--- Check MACD/Signal crossover
   if(AlertOnMACDCross)
   {
      // Bullish crossover
      if(MACDBuffer[1] > SignalBuffer[1] && MACDBuffer[2] <= SignalBuffer[2])
      {
         Alert("Brooki MACD-RSI: MACD Bullish Crossover on ", Symbol(), " ", Period());
         lastAlertTime = Time[0];
      }
      // Bearish crossover
      else if(MACDBuffer[1] < SignalBuffer[1] && MACDBuffer[2] >= SignalBuffer[2])
      {
         Alert("Brooki MACD-RSI: MACD Bearish Crossover on ", Symbol(), " ", Period());
         lastAlertTime = Time[0];
      }
   }
   
   //--- Check RSI levels
   if(AlertOnRSILevels)
   {
      // Overbought
      if(RSIBuffer[1] >= RSI_Overbought && RSIBuffer[2] < RSI_Overbought)
      {
         Alert("Brooki MACD-RSI: RSI Overbought (", DoubleToString(RSIBuffer[1], 2), ") on ", Symbol(), " ", Period());
         lastAlertTime = Time[0];
      }
      // Oversold
      else if(RSIBuffer[1] <= RSI_Oversold && RSIBuffer[2] > RSI_Oversold)
      {
         Alert("Brooki MACD-RSI: RSI Oversold (", DoubleToString(RSIBuffer[1], 2), ") on ", Symbol(), " ", Period());
         lastAlertTime = Time[0];
      }
   }
}

//+------------------------------------------------------------------+
//| Helper function to get bar time                                  |
//+------------------------------------------------------------------+
//--- Note: Time[] array is used directly in the alerts
//+------------------------------------------------------------------+
