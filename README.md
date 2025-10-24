# MultiRequestEA (MT4)

اکسپرت چندمنظوره برای متاتریدر 4 که چند خواسته‌ی رایج را تلفیق می‌کند: ورود بر اساس کراس مووینگ‌اوریج، فیلتر RSI/ADX، مدیریت ریسک درصدی یا لات ثابت، حدضرر/حدسود ثابت یا بر پایه ATR، بریک‌ایون، تریلینگ (ثابت یا ATR)، بستن قسمتی و فیلترهای اسپرد/زمان معاملاتی.

## نصب
- فایل `MultiRequestEA.mq4` را در مسیر `MQL4/Experts` کپی کنید و متاتریدر را ری‌استارت کنید.
- در Navigator روی اکسپرت دابل‌کلیک کرده و روی چارت موردنظر Attach کنید.
- گزینه AutoTrading را روشن کنید.

## ورودی‌ها (Inputs)
- Strategy:
  - `AllowBuy/AllowSell`: اجازه خرید/فروش
  - `OneTradePerBar`: جلوگیری از تکرار معامله در همان کندل
  - `MaxOpenTradesPerSymbol`: سقف تعداد معاملات باز این نماد
- MA Crossover:
  - `UseMACrossover`, `FastMAPeriod`, `SlowMAPeriod`, `MAMethod`, `MAPrice`
- RSI Filter:
  - `UseRSIFilter`, `RSIPeriod`, `RSI_BuyLevel`, `RSI_SellLevel`
- ADX Filter:
  - `UseADXFilter`, `ADXPeriod`, `ADXMinStrength`
- Risk:
  - `UseRiskPercent` (اگر false باشد از `FixedLot` استفاده می‌شود)
  - `RiskPercent`، `FixedLot`
- Stops/Targets:
  - `UseStopLoss`, `StopLossPips`
  - `UseTakeProfit`, `TakeProfitPips`
- ATR Stops (اختیاری):
  - `UseATRStops`, `ATRPeriod`, `ATR_SL_Multiplier`, `ATR_TP_Multiplier`
- Trailing/Breakeven/Partial:
  - `UseTrailingStop`, `TrailingStartPips`, `TrailingStepPips`, `UseATRTrailing`, `ATR_Trail_Multiplier`
  - `UseBreakEven`, `BreakEvenTriggerPips`, `BreakEvenOffsetPips`
  - `UsePartialClose`, `PartialCloseTriggerPips`, `PartialClosePortion`
- Filters:
  - `MaxSpreadPoints`, `SlippagePoints`
  - `UseTimeFilter`, `TradeStartHour`, `TradeEndHour`
- Misc:
  - `MagicBase`, `TradeComment`

## منطق ورود
- اگر `UseMACrossover` فعال باشد، تنها هنگام کراس EMA/MA سریع و کند وارد می‌شود:
  - کراس رو به بالا: شرط خرید
  - کراس رو به پایین: شرط فروش
- سپس فیلترها اعمال می‌شود:
  - RSI: برای خرید باید RSI ≥ `RSI_BuyLevel` و برای فروش RSI ≤ `RSI_SellLevel` باشد
  - ADX: اگر فعال باشد، قدرت روند ≥ `ADXMinStrength` و DIها همسو باشند
- فیلترهای جلوگیری: اسپرد ≤ `MaxSpreadPoints` و اگر `UseTimeFilter` فعال است، فقط بین `TradeStartHour` تا `TradeEndHour`
- محدودکننده: حداکثر معاملات باز نماد و یک معامله در هر کندل (اختیاری)

## مدیریت ریسک و سفارش
- اگر `UseRiskPercent = true` باشد، حجم بر اساس درصد ریسک و فاصله SL (به پوینت) محاسبه می‌شود؛ در غیر این صورت از `FixedLot` استفاده می‌شود.
- SL/TP می‌تواند ثابت بر حسب پیپ یا بر پایه ATR باشد.
- سفارش‌ها با `MagicBase` ترکیبی (به‌ازای نماد/تایم‌فریم) ارسال می‌شوند.

## مدیریت معامله
- Break-even: پس از رسیدن به `BreakEvenTriggerPips`، SL به BE±Offset منتقل می‌شود.
- Trailing: از `TrailingStartPips` فعال شده و با گام ثابت (`TrailingStepPips`) یا بر اساس ATR (`UseATRTrailing`) حرکت می‌کند.
- Partial Close: یک‌بار در `PartialCloseTriggerPips` درصدی از حجم (`PartialClosePortion`) بسته می‌شود.

## نکات
- مقدار `MaxSpreadPoints` بر اساس Points کارگزار است.
- برای نمادهای 5/3 رقمی تبدیل پیپ به پوینت خودکار انجام می‌شود.
- همیشه نتایج را ابتدا در حساب دمو تست کنید.

## فایل‌ها
- `MultiRequestEA.mq4`: کد اکسپرت
