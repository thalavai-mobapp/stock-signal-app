# StockSignal — Flutter App
NSE/BSE stock recommendation app using Support & Resistance analysis.

---

## Project structure

```
lib/
  main.dart                          ← App entry point
  models/
    stock_data.dart                  ← StockData + SignalResult models
  services/
    yahoo_finance_service.dart       ← Yahoo Finance v8 API + cache
    sr_engine.dart                   ← S&R formula (BUY/HOLD/SELL)
  screens/
    home_screen.dart                 ← Main UI screen
  widgets/
    stock_header.dart                ← Live price + OHLCV display
    signal_card.dart                 ← BUY/HOLD/SELL result card
    metrics_row.dart                 ← Score, volume ratio, 52wk, zone
    sr_price_bar.dart                ← Visual S&R price position bar
```

---

## Setup

### 1. Install dependencies
```bash
cd stock_signal_app
flutter pub get
```

### 2. Add Android internet permission
In `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

### 3. iOS — allow HTTP (for prototype only)
In `ios/Runner/Info.plist`, add:
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

> In production with HTTPS APIs this is not needed.

### 4. Run the app
```bash
flutter run
```

---

## How to use

1. Type a stock symbol: `RELIANCE`, `TCS`, `INFY`, or with exchange suffix `RELIANCE.NS` (NSE) / `RELIANCE.BO` (BSE)
2. Tap **Fetch** — live data loads from Yahoo Finance (~15 min delayed)
3. Enter the support and resistance levels you identified from your chart
4. Tap **Analyze & Get Signal** — the S&R engine runs and returns BUY / HOLD / SELL

---

## S&R Formula

```
score = (proximity_to_support × 0.5)
      + (volume_ratio / 2 × 0.3)
      + (52wk_position × 0.2)

BUY  → price within 3% of support  AND  volume ≥ 1.2× average
SELL → price within 3% of resistance  AND  volume ≥ 1.2× average
HOLD → all other conditions
```

---

## Yahoo Finance API details

**Endpoint used:**
```
GET https://query1.finance.yahoo.com/v8/finance/quoteSummary/{SYMBOL}?modules=price
```

**Symbol format:**
| Exchange | Suffix | Example |
|----------|--------|---------|
| NSE      | .NS    | RELIANCE.NS |
| BSE      | .BO    | RELIANCE.BO |

**Data returned (fields used):**
- `regularMarketPrice` → current price
- `regularMarketOpen/High/Low` → OHLC today
- `regularMarketVolume` → today's volume
- `averageDailyVolume10Day` → 10-day avg volume
- `fiftyTwoWeekHigh/Low` → 52-week range
- `regularMarketChange/ChangePercent` → day change

**Rate limits:** ~100 requests/hour per IP. The app has a 30-second in-memory cache to reduce calls.

**Crumb authentication (if you get 401 errors):**
Yahoo occasionally requires a crumb token. Implement:
```dart
// 1. GET https://finance.yahoo.com → extract 'crumb' from response cookie
// 2. Include crumb as query param: ?crumb=YOUR_CRUMB&modules=price
// 3. Include cookie header from step 1
```

---

## Production upgrade path

| Need | Replace with |
|------|-------------|
| Real-time live prices | Zerodha Kite Connect WebSocket |
| SEBI compliant + 1-sec data | TrueData API |
| Free broker API | Upstox API |
| Better state management | Riverpod or BLoC |
| Persistent history | SQLite via `sqflite` |
| Push alerts on signal | Firebase Cloud Messaging |

---

## Disclaimer

This app is for **educational / prototyping purposes only**.
Yahoo Finance data is unofficial, ~15 min delayed, and must not be
used for real trading decisions. The S&R signals are algorithmic
indicators — always consult a SEBI-registered advisor before investing.
