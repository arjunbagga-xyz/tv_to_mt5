//+------------------------------------------------------------------+
//|                                           TradingViewBridge.mq5 |
//|                      Copyright 2025, Your Name & Co. |
//|                                      https://www.example.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2025, Your Name & Co."
#property link      "https://www.example.com"
#property version   "1.00"

#include <Trade\Trade.mqh>

//--- Global variables
CTrade trade;
string signal_file_path;
int    file_handle;

//--- Signal parameters
string signal_action = "";
string signal_symbol = "";
double signal_lots = 0.0;
double signal_risk_usd = 0.0;
double signal_sl = 0.0;
double signal_tp = 0.0;

//+------------------------------------------------------------------+
//| Reset signal parameters before reading a new signal              |
//+------------------------------------------------------------------+
void ResetSignalParameters()
{
    signal_action = "";
    signal_symbol = "";
    signal_lots = 0.0;
    signal_risk_usd = 0.0;
    signal_sl = 0.0;
    signal_tp = 0.0;
}

//+------------------------------------------------------------------+
//| Parse a line from the signal file                                |
//+------------------------------------------------------------------+
void ParseLine(string line)
{
    string parts[];
    if(StringSplit(line, '=', parts) == 2)
    {
        string key = StringTrim(parts[0]);
        string value = StringTrim(parts[1]);

        if(key == "action") signal_action = value;
        else if(key == "symbol") signal_symbol = value;
        else if(key == "lots") signal_lots = StringToDouble(value);
        else if(key == "risk_usd") signal_risk_usd = StringToDouble(value);
        else if(key == "sl") signal_sl = StringToDouble(value);
        else if(key == "tp") signal_tp = StringToDouble(value);
    }
}

//+------------------------------------------------------------------+
//| Calculate Lot Size based on risk in USD                          |
//+------------------------------------------------------------------+
double CalculateLotSize(string symbol, double risk_usd, double sl_price)
{
    MqlTick latest_tick;
    if(!SymbolInfoTick(symbol, latest_tick))
    {
        Print("Could not get tick for symbol: ", symbol);
        return 0.0;
    }

    double entry_price = (signal_action == "buy") ? latest_tick.ask : latest_tick.bid;

    //--- Get symbol properties
    double tick_size = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
    double tick_value = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);

    if (tick_value <= 0 || tick_size <= 0)
    {
        Print("Invalid tick value or tick size for ", symbol);
        return 0.0;
    }

    //--- Calculate loss in USD for 1 lot
    double loss_in_ticks = MathAbs(entry_price - sl_price) / tick_size;
    double loss_per_lot = loss_in_ticks * tick_value;

    if (loss_per_lot <= 0)
    {
        Print("Stop loss is too close or invalid (", sl_price, "). Cannot calculate lot size.");
        return 0.0;
    }

    //--- Calculate the lot size
    double lot_size = risk_usd / loss_per_lot;

    return lot_size;
}

//+------------------------------------------------------------------+
//| Execute the trade based on the parsed signal                     |
//+------------------------------------------------------------------+
void ExecuteTrade()
{
    if(signal_action == "" || signal_symbol == "")
    {
        Print("Invalid signal: action or symbol is missing.");
        return;
    }

    if(!SymbolSelect(signal_symbol, true))
    {
        Print("Could not select symbol: ", signal_symbol);
        return;
    }

    MqlTick latest_tick;
    if(!SymbolInfoTick(signal_symbol, latest_tick))
    {
        Print("Could not get tick for symbol: ", signal_symbol);
        return;
    }

    double price = 0;
    ENUM_ORDER_TYPE order_type;

    if(signal_action == "buy")
    {
        price = latest_tick.ask;
        order_type = ORDER_TYPE_BUY;
    }
    else if(signal_action == "sell")
    {
        price = latest_tick.bid;
        order_type = ORDER_TYPE_SELL;
    }
    else
    {
        Print("Invalid action: '", signal_action, "'. Use 'buy' or 'sell'.");
        return;
    }

    double volume = 0;
    if(signal_lots > 0)
    {
        volume = signal_lots;
    }
    else if(signal_risk_usd > 0 && signal_sl > 0)
    {
        volume = CalculateLotSize(signal_symbol, signal_risk_usd, signal_sl);
    }
    else
    {
        Print("Invalid trade size: specify 'lots' or 'risk_usd' with 'sl'.");
        return;
    }

    //--- Normalize and check volume
    double min_volume = SymbolInfoDouble(signal_symbol, SYMBOL_VOLUME_MIN);
    double max_volume = SymbolInfoDouble(signal_symbol, SYMBOL_VOLUME_MAX);
    double step_volume = SymbolInfoDouble(signal_symbol, SYMBOL_VOLUME_STEP);

    volume = MathRound(volume / step_volume) * step_volume;

    if(volume < min_volume)
    {
        Print("Calculated volume ", volume, " is below minimum ", min_volume, ". Adjusting to minimum.");
        volume = min_volume;
    }

    if(volume > max_volume)
    {
        Print("Calculated volume ", volume, " is above maximum ", max_volume, ". Adjusting to maximum.");
        volume = max_volume;
    }

    //--- Execute trade
    Print("Executing Trade: ", signal_action, " ", volume, " ", signal_symbol, " at ", price, " SL:", signal_sl, " TP:", signal_tp);
    trade.PositionOpen(signal_symbol, order_type, volume, price, signal_sl, signal_tp, "Signal from TV");
}

//+------------------------------------------------------------------+
//| Process the signal file                                          |
//+------------------------------------------------------------------+
void ProcessSignalFile()
{
    string line;
    ResetSignalParameters();

    file_handle = FileOpen(signal_file_path, FILE_READ|FILE_TXT);

    if(file_handle != INVALID_HANDLE)
    {
        while(!FileIsEnding(file_handle))
        {
            line = FileReadString(file_handle);
            ParseLine(line);
        }
        FileClose(file_handle);

        ExecuteTrade();

        FileDelete(signal_file_path);
    }
}

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    signal_file_path = TerminalInfoString(TERMINAL_DATA_PATH) + "\\MQL5\\Files\\trade_signal.txt";
    Print("Monitoring signal file: ", signal_file_path);
    EventSetTimer(1);
    return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    EventKillTimer();
}

//+------------------------------------------------------------------+
//| Expert timer function                                            |
//+------------------------------------------------------------------+
void OnTimer()
{
    if(FileIsExist(signal_file_path))
    {
        ProcessSignalFile();
    }
}

//+------------------------------------------------------------------+
//| Tick function (not used in this EA)                              |
//+------------------------------------------------------------------+
void OnTick()
{
  //---
}
//+------------------------------------------------------------------+