//+------------------------------------------------------------------+
//|                                           MT4_EA_Test.mq4        |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property strict

//--- Test parameters
input bool     TestMode = true;             // Test Mode (No real trades)
input int      TestPeriod = 100;            // Number of bars to test
input double   TestLotSize = 0.1;           // Test lot size

//--- Global variables
double testResults[][4]; // [bar, signal, price, profit]
int testCount = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    if(TestMode)
    {
        Print("Starting EA Test Mode...");
        ArrayResize(testResults, TestPeriod);
        testCount = 0;
    }
    return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    if(!TestMode)
        return;
    
    if(testCount >= TestPeriod)
        return;
    
    // Test signals
    TestSignals();
    testCount++;
    
    if(testCount >= TestPeriod)
    {
        PrintTestResults();
    }
}

//+------------------------------------------------------------------+
//| Test trading signals                                             |
//+------------------------------------------------------------------+
void TestSignals()
{
    // Get technical indicators
    double rsi = iRSI(Symbol(), 0, 14, PRICE_CLOSE, 1);
    double ma = iMA(Symbol(), 0, 20, 0, MODE_SMA, PRICE_CLOSE, 1);
    double macd_main = iMACD(Symbol(), 0, 12, 26, 9, PRICE_CLOSE, MODE_MAIN, 1);
    double macd_signal = iMACD(Symbol(), 0, 12, 26, 9, PRICE_CLOSE, MODE_SIGNAL, 1);
    
    double currentPrice = Close[1];
    int signal = 0; // 0 = no signal, 1 = buy, -1 = sell
    
    // Buy Signal
    if(rsi < 30 && currentPrice > ma && macd_main > macd_signal)
    {
        signal = 1;
    }
    // Sell Signal
    else if(rsi > 70 && currentPrice < ma && macd_main < macd_signal)
    {
        signal = -1;
    }
    
    // Store test results
    testResults[testCount][0] = testCount;
    testResults[testCount][1] = signal;
    testResults[testCount][2] = currentPrice;
    testResults[testCount][3] = 0; // Will be calculated later
}

//+------------------------------------------------------------------+
//| Print test results                                               |
//+------------------------------------------------------------------+
void PrintTestResults()
{
    int buySignals = 0;
    int sellSignals = 0;
    int totalSignals = 0;
    
    Print("=== EA Test Results ===");
    Print("Test Period: ", TestPeriod, " bars");
    Print("Symbol: ", Symbol());
    Print("Timeframe: ", Period());
    Print("");
    
    for(int i = 0; i < testCount; i++)
    {
        if(testResults[i][1] == 1)
        {
            buySignals++;
            totalSignals++;
            Print("Bar ", i, ": BUY signal at price ", testResults[i][2]);
        }
        else if(testResults[i][1] == -1)
        {
            sellSignals++;
            totalSignals++;
            Print("Bar ", i, ": SELL signal at price ", testResults[i][2]);
        }
    }
    
    Print("");
    Print("=== Summary ===");
    Print("Total Signals: ", totalSignals);
    Print("Buy Signals: ", buySignals);
    Print("Sell Signals: ", sellSignals);
    Print("Signal Frequency: ", DoubleToStr((double)totalSignals/testCount*100, 2), "%");
    
    if(totalSignals > 0)
    {
        Print("Buy/Sell Ratio: ", DoubleToStr((double)buySignals/sellSignals, 2));
    }
    
    Print("=== Test Completed ===");
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    if(TestMode)
    {
        Print("Test mode deinitialized. Reason: ", reason);
    }
}