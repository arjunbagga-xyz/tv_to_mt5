# TradingView to MT5 Bridge

This project provides a simple and lightweight bridge to send webhook alerts from TradingView and have them automatically execute trades in your MetaTrader 5 (MT5) terminal.

## How It Works

The bridge consists of two main components that run on your local computer:

1.  **Python Webhook Listener:** A small desktop application with a user interface that listens for incoming HTTP requests from TradingView.
2.  **MQL5 Expert Advisor (EA):** An EA that you run in your MT5 terminal. It monitors a file for trade signals and executes them.

The process is as follows:
- You configure an alert in TradingView to send a webhook to the Python listener.
- The listener receives the webhook and writes the trade command to a file (`trade_signal.txt`).
- The MT5 EA detects the new command in the file, parses it, and executes the trade.

## Setup Instructions

### Step 1: Install Python

If you don't have Python installed, download and install it from [python.org](https://www.python.org/).

### Step 2: Set up the MT5 Expert Advisor

1.  Open the `TradingViewBridge.mq5` file.
2.  In your MT5 terminal, go to `File > Open Data Folder`.
3.  Navigate to the `MQL5\Experts` directory.
4.  Copy the `TradingViewBridge.mq5` file into this directory.
5.  In the MT5 Navigator window, right-click on "Experts" and select "Refresh".
6.  `TradingViewBridge` should now appear in the list of Expert Advisors.
7.  Attach the `TradingViewBridge` EA to the chart of your choice. Make sure "Algo Trading" is enabled.

### Step 3: Run the Python Listener

1.  Open a terminal or command prompt.
2.  Navigate to the directory where `webhook_listener.py` is located.
3.  Run the script: `python webhook_listener.py`
4.  The listener's UI will appear. Click the **"Start"** button.
5.  The UI will display a webhook URL (e.g., `http://YOUR_LOCAL_IP:8000`). Copy this URL.

### Step 4: Configure Port Forwarding

For TradingView's servers to reach the listener on your PC, you must configure **port forwarding** on your router.

1.  Log in to your home router's admin panel.
2.  Find the "Port Forwarding" or "Virtual Server" section.
3.  Create a new rule to forward incoming traffic on **TCP port 8000** to the local IP address of your computer (the one displayed in the listener UI).

*Note: This step is critical. If port forwarding is not set up correctly, TradingView will not be able to connect to your listener.*

### Step 5: Configure TradingView Alerts

1.  In TradingView, create a new alert.
2.  In the alert settings, check the **"Webhook URL"** box.
3.  Paste the URL you copied from the Python listener.
4.  In the **"Message"** box, enter your trade command using the format below.

#### Alert Message Format

Use `key=value` pairs, with each pair on a new line.

**Required Parameters:**
- `action`: `buy` or `sell`
- `symbol`: The currency pair or symbol (e.g., `EURUSD`)

**Position Sizing (use one):**
- `lots`: A fixed lot size (e.g., `lots=0.1`).
- `risk_usd`: The amount in your account's currency to risk. The EA will calculate the lot size based on your stop loss (e.g., `risk_usd=100`).

**Optional Parameters:**
- `sl`: Stop loss price (e.g., `sl=1.12345`).
- `tp`: Take profit price (e.g., `tp=1.12545`).

**Example Alert Message:**
```
action=buy
symbol=GBPUSD
risk_usd=75
sl={{plot("MySL")}}
tp={{plot("MyTP")}}
```
*(This example assumes your TradingView script plots your SL and TP values)*

You are now ready to receive TradingView alerts and have them automatically traded in your MT5 terminal!