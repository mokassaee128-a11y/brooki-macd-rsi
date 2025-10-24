//+------------------------------------------------------------------+
//|                                           Advanced_MT4_EA.mq4    |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property strict

//--- Input parameters
input double   RiskPercent = 2.0;           // Risk per trade (%)
input int      RSI_Period = 14;             // RSI Period
input int      MA_Period = 20;              // Moving Average Period
input int      MACD_Fast = 12;              // MACD Fast EMA
input int      MACD_Slow = 26;              // MACD Slow EMA
input int      MACD_Signal = 9;             // MACD Signal
input double   RSI_Overbought = 70.0;       // RSI Overbought Level
input double   RSI_Oversold = 30.0;         // RSI Oversold Level
input int      StopLoss_Pips = 50;          // Stop Loss in Pips
input int      TakeProfit_Pips = 100;       // Take Profit in Pips
input int      MaxPositions = 3;            // Maximum Open Positions
input int      StartHour = 8;               // Trading Start Hour
input int      EndHour = 18;                // Trading End Hour
input bool     UseTrailingStop = true;     // Use Trailing Stop
input int      TrailingStop_Pips = 30;     // Trailing Stop in Pips
input int      MagicNumber = 12345;        // Magic Number

//--- Global variables
double point;
int digits;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    point = MarketInfo(Symbol(), MODE_POINT);
    digits = (int)MarketInfo(Symbol(), MODE_DIGITS);
    
    if(digits == 5 || digits == 3)
        point *= 10;
    
    Print("EA initialized successfully");
    return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    Print("EA deinitialized. Reason: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    // Check if it's trading time
    if(!IsTradingTime())
        return;
    
    // Check maximum positions
    if(CountPositions() >= MaxPositions)
        return;
    
    // Manage existing positions
    ManagePositions();
    
    // Look for new trading opportunities
    CheckForSignals();
}

//+------------------------------------------------------------------+
//| Check if current time is within trading hours                   |
//+------------------------------------------------------------------+
bool IsTradingTime()
{
    int currentHour = Hour();
    return (currentHour >= StartHour && currentHour < EndHour);
}

//+------------------------------------------------------------------+
//| Count open positions for this EA                                |
//+------------------------------------------------------------------+
int CountPositions()
{
    int count = 0;
    for(int i = 0; i < OrdersTotal(); i++)
    {
        if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
        {
            if(OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber)
                count++;
        }
    }
    return count;
}

//+------------------------------------------------------------------+
//| Manage existing positions (Trailing Stop)                       |
//+------------------------------------------------------------------+
void ManagePositions()
{
    if(!UseTrailingStop)
        return;
    
    for(int i = 0; i < OrdersTotal(); i++)
    {
        if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
        {
            if(OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber)
            {
                double newStopLoss = 0;
                bool modify = false;
                
                if(OrderType() == OP_BUY)
                {
                    double trail = Bid - (TrailingStop_Pips * point);
                    if(trail > OrderStopLoss() + (10 * point))
                    {
                        newStopLoss = trail;
                        modify = true;
                    }
                }
                else if(OrderType() == OP_SELL)
                {
                    double trail = Ask + (TrailingStop_Pips * point);
                    if(trail < OrderStopLoss() - (10 * point) || OrderStopLoss() == 0)
                    {
                        newStopLoss = trail;
                        modify = true;
                    }
                }
                
                if(modify)
                {
                    bool result = OrderModify(OrderTicket(), OrderOpenPrice(), newStopLoss, OrderTakeProfit(), 0, clrNONE);
                    if(!result)
                        Print("Error modifying order: ", GetLastError());
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Check for trading signals                                        |
//+------------------------------------------------------------------+
void CheckForSignals()
{
    // Get technical indicators
    double rsi = iRSI(Symbol(), 0, RSI_Period, PRICE_CLOSE, 1);
    double ma = iMA(Symbol(), 0, MA_Period, 0, MODE_SMA, PRICE_CLOSE, 1);
    double macd_main = iMACD(Symbol(), 0, MACD_Fast, MACD_Slow, MACD_Signal, PRICE_CLOSE, MODE_MAIN, 1);
    double macd_signal = iMACD(Symbol(), 0, MACD_Fast, MACD_Slow, MACD_Signal, PRICE_CLOSE, MODE_SIGNAL, 1);
    
    double currentPrice = Close[1];
    
    // Buy Signal: RSI oversold + Price above MA + MACD bullish
    if(rsi < RSI_Oversold && currentPrice > ma && macd_main > macd_signal)
    {
        OpenPosition(OP_BUY);
    }
    
    // Sell Signal: RSI overbought + Price below MA + MACD bearish
    if(rsi > RSI_Overbought && currentPrice < ma && macd_main < macd_signal)
    {
        OpenPosition(OP_SELL);
    }
}

//+------------------------------------------------------------------+
//| Open a new position                                              |
//+------------------------------------------------------------------+
void OpenPosition(int orderType)
{
    double price, stopLoss, takeProfit;
    double lotSize = CalculateLotSize();
    
    if(orderType == OP_BUY)
    {
        price = Ask;
        stopLoss = price - (StopLoss_Pips * point);
        takeProfit = price + (TakeProfit_Pips * point);
    }
    else
    {
        price = Bid;
        stopLoss = price + (StopLoss_Pips * point);
        takeProfit = price - (TakeProfit_Pips * point);
    }
    
    int ticket = OrderSend(Symbol(), orderType, lotSize, price, 3, stopLoss, takeProfit, 
                          "Advanced EA", MagicNumber, 0, clrNONE);
    
    if(ticket > 0)
    {
        Print("Position opened successfully. Ticket: ", ticket);
    }
    else
    {
        Print("Error opening position: ", GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Calculate lot size based on risk percentage                     |
//+------------------------------------------------------------------+
double CalculateLotSize()
{
    double accountBalance = AccountBalance();
    double riskAmount = accountBalance * (RiskPercent / 100.0);
    double tickValue = MarketInfo(Symbol(), MODE_TICKVALUE);
    double stopLossPoints = StopLoss_Pips * point;
    
    double lotSize = riskAmount / (stopLossPoints / tickValue);
    
    // Normalize lot size
    double minLot = MarketInfo(Symbol(), MODE_MINLOT);
    double maxLot = MarketInfo(Symbol(), MODE_MAXLOT);
    double lotStep = MarketInfo(Symbol(), MODE_LOTSTEP);
    
    lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
    lotSize = NormalizeDouble(lotSize / lotStep, 0) * lotStep;
    
    return lotSize;
}

//+------------------------------------------------------------------+
//| Get current price                                                |
//+------------------------------------------------------------------+
double GetCurrentPrice(int orderType)
{
    if(orderType == OP_BUY)
        return Ask;
    else
        return Bid;
}

//+------------------------------------------------------------------+
//| Display account information                                      |
//+------------------------------------------------------------------+
void DisplayInfo()
{
    Comment("Advanced MT4 EA\n",
            "Account Balance: $", DoubleToStr(AccountBalance(), 2), "\n",
            "Open Positions: ", CountPositions(), "/", MaxPositions, "\n",
            "Current Time: ", TimeToStr(TimeCurrent()), "\n",
            "Trading Time: ", StartHour, ":00 - ", EndHour, ":00");
}

//+------------------------------------------------------------------+
//| Expert chart event function                                      |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
    if(id == CHARTEVENT_CHART_CHANGE)
    {
        DisplayInfo();
    }
}