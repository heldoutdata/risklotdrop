//+------------------------------------------------------------------+
//|                                                  RiskLotDrop.mq5 |
//|  Drop this script on the chart at your stop-loss price. It works |
//|  out the lot size that risks a set share of the account, rounds  |
//|  it down to the broker's volume step, and tells you when even    |
//|  the minimum lot would risk more than you planned.               |
//|  It never places an order.                                       |
//+------------------------------------------------------------------+
#property copyright "heldoutdata"
#property link      "https://github.com/heldoutdata"
#property version   "1.00"
#property strict
#property script_show_inputs

enum ENUM_RISK_BASE
  {
   RISK_BALANCE     = 0, // Balance
   RISK_EQUITY      = 1, // Equity
   RISK_FREE_MARGIN = 2  // Free margin
  };

input double         InpRiskPercent   = 1.0;          // Risk per trade, % of base
input ENUM_RISK_BASE InpRiskBase      = RISK_BALANCE; // Base for the risk
input double         InpCommissionRT  = 0.0;          // Commission per lot, round trip, account currency
input double         InpEntryPrice    = 0.0;          // Entry price (0 = current market price)

//+------------------------------------------------------------------+
double RiskBaseAmount()
  {
   switch(InpRiskBase)
     {
      case RISK_EQUITY:      return AccountInfoDouble(ACCOUNT_EQUITY);
      case RISK_FREE_MARGIN: return AccountInfoDouble(ACCOUNT_MARGIN_FREE);
      default:               return AccountInfoDouble(ACCOUNT_BALANCE);
     }
  }

//+------------------------------------------------------------------+
//| Money lost per 1.00 lot if price moves from entry to stop        |
//+------------------------------------------------------------------+
bool LossPerLot(const string symbol, const ENUM_ORDER_TYPE type,
                const double entry, const double stop, double &loss)
  {
   double profit = 0.0;
   if(!OrderCalcProfit(type, symbol, 1.0, entry, stop, profit))
      return false;
   loss = -profit;
   return true;
  }

//+------------------------------------------------------------------+
double RoundDownToStep(const double lots, const double step)
  {
   if(step <= 0.0)
      return lots;
   return MathFloor(lots / step + 1e-9) * step;
  }

//+------------------------------------------------------------------+
int StepDigits(const double step)
  {
   int digits = 0;
   double s = step;
   while(digits < 8 && MathAbs(s - MathRound(s)) > 1e-9)
     {
      s *= 10.0;
      digits++;
     }
   return digits;
  }

//+------------------------------------------------------------------+
void OnStart()
  {
   const string symbol = _Symbol;
   const double stop   = ChartPriceOnDropped();
   if(stop <= 0.0)
     {
      Alert("RiskLotDrop: drag the script onto the chart at your stop-loss price.");
      return;
     }
   if(InpRiskPercent <= 0.0)
     {
      Alert("RiskLotDrop: risk per trade must be above zero.");
      return;
     }

   MqlTick tick;
   if(!SymbolInfoTick(symbol, tick))
     {
      Alert("RiskLotDrop: no price for ", symbol, ".");
      return;
     }

   // A stop below the entry means a buy, above it a sell. Without a typed
   // entry price, the current bid stands in for the entry.
   const double ref    = (InpEntryPrice > 0.0) ? InpEntryPrice : tick.bid;
   const bool   is_buy = (stop < ref);
   const ENUM_ORDER_TYPE type = is_buy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   double entry = InpEntryPrice;
   if(entry <= 0.0)
      entry = is_buy ? tick.ask : tick.bid;
   if((is_buy && stop >= entry) || (!is_buy && stop <= entry))
     {
      Alert("RiskLotDrop: the stop is on the wrong side of the entry price.");
      return;
     }

   double loss_per_lot = 0.0;
   if(!LossPerLot(symbol, type, entry, stop, loss_per_lot) || loss_per_lot <= 0.0)
     {
      Alert("RiskLotDrop: could not value the stop distance (error ", GetLastError(), ").");
      return;
     }

   // A buy fills at the ask and a sell at the bid, and the stop is hit on
   // the other side, so the entry-to-stop distance already holds the spread.
   const double cost_per_lot = loss_per_lot + MathMax(InpCommissionRT, 0.0);

   const double base       = RiskBaseAmount();
   const double risk_money = base * InpRiskPercent / 100.0;
   const double vol_min    = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
   const double vol_max    = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
   const double vol_step   = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
   const int    vdigits    = StepDigits(vol_step);
   const string ccy        = AccountInfoString(ACCOUNT_CURRENCY);

   double lots = RoundDownToStep(risk_money / cost_per_lot, vol_step);
   lots = MathMin(lots, vol_max);
   const double min_lot_risk_pct = cost_per_lot * vol_min / base * 100.0;

   string msg = StringFormat("%s %s, stop %s (entry %s)\n",
                             symbol, is_buy ? "BUY" : "SELL",
                             DoubleToString(stop, _Digits), DoubleToString(entry, _Digits));
   msg += StringFormat("Risk %.2f%% of %s = %.2f %s\n", InpRiskPercent,
                       EnumToString(InpRiskBase), risk_money, ccy);
   msg += StringFormat("Loss per 1.00 lot incl. costs: %.2f %s\n", cost_per_lot, ccy);

   if(lots < vol_min)
     {
      msg += StringFormat("NO TRADE: minimum lot %s would risk %.2f%%, above your %.2f%%.",
                          DoubleToString(vol_min, vdigits), min_lot_risk_pct, InpRiskPercent);
     }
   else
     {
      double margin = 0.0;
      const bool margin_ok = OrderCalcMargin(type, symbol, lots, entry, margin);
      const double actual_risk = cost_per_lot * lots;
      msg += StringFormat("LOT SIZE: %s  (actual risk %.2f %s = %.2f%%)\n",
                          DoubleToString(lots, vdigits), actual_risk, ccy,
                          actual_risk / base * 100.0);
      if(margin_ok)
         msg += StringFormat("Margin needed: %.2f %s, free margin %.2f %s",
                             margin, ccy, AccountInfoDouble(ACCOUNT_MARGIN_FREE), ccy);
     }

   Comment(msg);
   Print(msg);
   Alert(msg);
  }
//+------------------------------------------------------------------+
