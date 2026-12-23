# RiskLotDrop

An MQL5 script for MetaTrader 5 that works out the lot size for a trade from where you drop it on the chart. Drop it at your stop-loss price and it tells you how many lots risk the share of the account you chose. It never places an order.

Also on the MQL5 Code Base: https://www.mql5.com/en/code/80877

There is also a paid panel version, [RiskLotDrop Pro](https://www.mql5.com/en/market/product/220250). It sizes the lot from a stop line you drag on the chart, sends the order after you confirm it, and can manage the exit with a partial close, break-even and a trailing stop.

## Install

1. Copy `RiskLotDrop.mq5` into `MQL5\Scripts\` (File > Open Data Folder in MetaTrader 5).
2. Open it in MetaEditor and press Compile, or right-click Scripts in the Navigator and choose Refresh.

## Use

Drag RiskLotDrop from the Navigator onto the chart and let go at the price where your stop will sit. Below the market means a buy, above it a sell. Check the inputs, press OK, and the answer shows as a chart comment, in the Experts log and in an alert.

Example on EURUSD, a USD account with a 10,000 balance, a commission of 7.00 per lot round trip, ask at 1.08520, script dropped at 1.08270:

```
EURUSD BUY, stop 1.08270 (entry 1.08520)
Risk 1.00% of RISK_BALANCE = 100.00 USD
Loss per 1.00 lot incl. costs: 257.00 USD
LOT SIZE: 0.38  (actual risk 97.66 USD = 0.98%)
Margin needed: 1374.59 USD, free margin 10000.00 USD
```

The 0.389 lots the maths gives is rounded down to 0.38, so the real risk ends a little under 1%. It never rounds up.

With a 200 USD balance the same trade gives:

```
NO TRADE: minimum lot 0.01 would risk 1.28%, above your 1.00%.
```

On a small account that line is the useful one. Most calculators would quietly hand you 0.01 lots and a bigger risk than you planned.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| Risk per trade, % of base | 1.0 | Share of the base you are willing to lose at the stop |
| Base for the risk | Balance | Balance, equity or free margin |
| Commission per lot, round trip | 0.0 | In account currency, see below |
| Entry price | 0.0 | 0 uses the current price; type a price to size a pending order |

## Set the commission

Leave it at 0 only if your account has no commission. On a raw-spread or ECN account it is part of the loss at the stop, and with a tight stop it can be a large part of it.

Enter it per 1.00 lot, round trip (open plus close), in your account currency. Brokers often quote it per side, or in USD when your account is in another currency, so convert first. A broker charging 3.50 USD per side per lot charges 7.00 USD round trip; on a EUR account at EURUSD 1.08 that is about 6.48 EUR.

## How it works out the loss

The loss from entry to stop for 1.00 lot comes from `OrderCalcProfit`, which uses the terminal's own contract size, tick value and currency conversion. That covers forex, metals, indices and CFDs in any account currency.

With no entry price typed, a buy enters at the ask and its stop is hit at the bid (the other way round for a sell), so the spread is already inside the distance. When you type an entry price for a pending order, the script uses it as given, so add the spread yourself if your entry was read from the bid line.

The lot is rounded down to the symbol's volume step and capped at its maximum. Swap is not included.

## License

MIT
