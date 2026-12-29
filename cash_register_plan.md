# Cash register: open, sell, count, close

Status: **plan only, no code yet** (29 December 2026)

## Context

The app knows what was sold and spent, but not how much cash should be in the drawer. If 200 Ks are missing in the evening, nobody sees it.

Three things are missing today:

- "Cash" is only a name. Anyone can rename, hide or delete it.
- A refund doesn't save how the customer got the money back.
- A supplier payment doesn't save how it was paid.

**Goal:**

1. **Cash is fixed:** the app always knows which payment method is cash.
2. **Payment method on refunds and supplier payments.** For all shops.
3. **Cash register:** open with an amount, work, count, close. Only for shops that turn it on.

---

## 1. What you will see

### Payments page: Cash is locked

```
┌──────────────────────────────┐
│ Cash                    🔒   │
│ The money in the drawer      │
├──────────────────────────────┤
│ KBZPay        Published  ⋮   │
│ Aung Aung · 09 000 000 001   │
│ + Add account                │
└──────────────────────────────┘
```

Cash has no edit, no delete, no hide and no "Add account". Nobody can mark another method as cash.

### Refund and supplier payment

The same choice as in Checkout:

| Where | First choice |
|---|---|
| **Create return** | The method of the sale. You can change it, for example KBZPay sale → cash refund |
| **New purchase**, under "Paid" | Cash. Only shown when an amount is typed |
| **Record payment** on a purchase | Cash |

The return page and the payment history of a purchase then show the method. Old records show none, because it was never saved.

### Settings: the guide comes first

Settings gets a section **Features**. A tap opens the guide of that feature, and the guide has the button that turns it on. So nobody turns it on without seeing what it does.

```
Settings                        About the cash register
┌──────────────────────────┐    ┌──────────────────────────┐
│ Features                 │    │ Do you need it?          │
│  Cash register     Off › │ →  │ What does it mean?       │
│  Batch stock       Off › │    │ How to use it   1 2 3 4  │
└──────────────────────────┘    │ Examples                 │
                                │ Good to know             │
                                ├──────────────────────────┤
                                │ [       Turn on        ] │
                                └──────────────────────────┘
```

- **Back** leaves it off.
- When it is on, the same page has a **Turn off** button, which asks first.
- The ⓘ button on the Cash register page opens the same guide again.
- The texts are in section 8. "Batch stock" is added by [its own plan](batch_stock_plan.md).

### Cash register (only when turned on)

**1. Open.** Until then, the Sell page shows only this:

```
┌──────────────────────────────┐
│       Register is closed     │
│      [  Open register  ]     │
└──────────────────────────────┘
              ↓
  Cash in the drawer   [ 10,000 ]
  Your name (optional) [        ]
  [            Open            ]
```

**2. Work.** Sales, expenses, refunds and supplier payments are recorded automatically. **More → Cash register** shows them, with a **Cash in / out** button for small change or money for the bank.

**3. Count.** Staff type the amount **before** they see the result:

```
  Count the drawer     [ 68,500 ]
  [            Next            ]
              ↓
  Opening cash            10,000
  Cash sales             +85,000
  Cash expenses           −5,000
  Cash refunds            −1,300
  Paid to suppliers      −20,000
  ──────────────────────────────
  Should be               68,700
  Counted                 68,500
  Short                     −200

  Not in the drawer
  KBZPay                  40,000

  Stays in the drawer  [ 10,000 ]
  Note (optional)      [        ]
  [ Count again ]  [   Close   ]
```

"Stays in the drawer" is suggested as the opening cash of the next day.

**4. History.** Every closed register with its difference, filtered with the date chips from Orders (`AppDateChips`). Tap one to see its report again.

---

## 2. Rules

### Cash

1. There is exactly **one** cash method. The database refuses a second one.
2. Its stored name is always `Cash`. The app shows it in its own language, so Burmese shops see a Burmese name.
3. Another payment method can't be named "Cash", because expenses save only the name.

### What is counted

4. **Should be = opening cash + everything that moved in cash.** Other methods are only listed.
5. A sale counts its total, not the received amount, because the change goes back to the customer.
6. **Only selling needs an open register.** An expense, refund or supplier payment saved while it is closed is not counted. That is correct: the next opening count already includes it.
7. A record with a date before the opening day is not counted, because that money was in an earlier count.
8. CSV import is never counted.

### Open and closed

9. Only one register can be open. It runs from open to close, so closing at 1 am is fine.
10. If it is still open from an earlier day, the Sell page says "Open since 28 Dec, 08:30" with a Close button. It doesn't block selling.
11. While it is **open**, editing or deleting an expense, return or supplier payment corrects the count.
12. A **closed** register never changes, also when its records are edited or deleted later. A refund for yesterday's sale counts today.
13. "Cash in / out" doesn't change the profit. Money the owner takes for private use stays an expense of the type **Drawing**, as today.

### On and off

- **Off** (first setting): the app works like today. Payment methods on refunds and supplier payments stay.
- **Turning it off** is only possible when the register is closed. The guide says so and links to the Cash register page.
- Turning it on or off is saved at once, without the Save button of Settings. Text that is typed there but not saved yet must stay.

---

## 3. Database

Tested on a throwaway database made from the current tables, with the full day from section 1.

The app is not launched yet, so there are no shops with a renamed or deleted Cash to repair.

### Step 1: Cash is fixed

```sql
ALTER TABLE payments ADD COLUMN is_cash INTEGER NOT NULL DEFAULT 0;

-- Payment 1 is the Cash that every new database starts with
UPDATE payments SET is_cash = 1, name = 'Cash', is_published = 1 WHERE id = 1;

CREATE UNIQUE INDEX IF NOT EXISTS idx_payments_cash
  ON payments (is_cash) WHERE is_cash = 1;
```

### Step 2: payment method on refunds and supplier payments

```sql
ALTER TABLE order_returns ADD COLUMN payment_id INTEGER REFERENCES payments(id);
-- For the amount paid when the purchase was saved
ALTER TABLE purchases ADD COLUMN payment_id INTEGER REFERENCES payments(id);
-- For each later payment
ALTER TABLE purchase_payments ADD COLUMN payment_id INTEGER REFERENCES payments(id);
```

`NULL` means "not known", for all old records. The app doesn't guess.

### Step 3: the register

```sql
ALTER TABLE settings ADD COLUMN cash_register_enabled INTEGER NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS cash_registers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  opened_at TEXT NOT NULL,
  opening_amount REAL NOT NULL,
  opened_by TEXT,
  closed_at TEXT,                    -- NULL = open
  expected_amount REAL,              -- saved when it is closed
  counted_amount REAL,
  kept_amount REAL,                  -- stays in the drawer
  closed_by TEXT,
  note TEXT
);
-- Only one can be open
CREATE UNIQUE INDEX IF NOT EXISTS idx_cash_registers_open
  ON cash_registers ((closed_at IS NULL)) WHERE closed_at IS NULL;

CREATE TABLE IF NOT EXISTS register_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  register_id INTEGER NOT NULL,
  type TEXT NOT NULL,                -- sale, refund, expense, purchase, cash_in, cash_out
  payment_id INTEGER,
  amount REAL NOT NULL,              -- +85000 or -5000
  note TEXT,
  order_id INTEGER,
  order_return_id INTEGER,
  expanse_id INTEGER,
  purchase_id INTEGER,
  purchase_payment_id INTEGER,
  created_at TEXT NOT NULL,
  FOREIGN KEY (register_id) REFERENCES cash_registers(id),
  FOREIGN KEY (payment_id) REFERENCES payments(id),
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (order_return_id) REFERENCES order_returns(id) ON DELETE SET NULL,
  FOREIGN KEY (expanse_id) REFERENCES expanses(id) ON DELETE SET NULL,
  FOREIGN KEY (purchase_id) REFERENCES purchases(id),
  FOREIGN KEY (purchase_payment_id) REFERENCES purchase_payments(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS idx_register_movements_register
  ON register_movements (register_id, id);
```

**Existing phones and old backups:** `DBProvider` adds all of this when it opens the database, as it does for units. The new tables don't go into `_requiredBackupTables`, so old backups still restore. New databases get the same from `createTables` and `_seedDefaults`.

---

## 4. Code

### New

| File | What |
|---|---|
| `lib/models/cash_register.dart`, `register_movement.dart` | One register, one movement |
| `lib/data/repositories/cash_register_repository.dart` | Open, count, close, history. `record(txn, …)` adds a movement if a register is open, and `remove(txn, …)` takes it out again. Both follow the rules of section 2 |
| `lib/controllers/cash_register_controller.dart` | The open register and the history. Permanent, because the Sell page needs it |
| `lib/pages/cash_register/cash_register_page.dart` | The movements, Cash in / out, Close and the history |
| `lib/pages/cash_register/` `open_register_form.dart`, `close_register_form.dart`, `cash_move_form.dart`, `register_report.dart` | The sheets and the report |
| `lib/pages/cash_register/cash_register_guide_page.dart` | The guide, built with `AppGuidePage` like the ⓘ guides of Units and Brands |
| `lib/widgets/form/payment_field.dart` | The choice of a payment method, for refunds and supplier payments |

### Every place where money moves

Each one records its movement **in the same transaction** as the record itself:

| Place | Movement |
|---|---|
| `OrderRepository.saveOrderWithProducts` | `sale` + |
| `OrderReturnRepository.createOrderReturn` | `refund` − |
| `OrderReturnRepository.deleteOrderReturn` | Removes it, if that register is still open |
| `ExpenseRepository.insert` | `expense` − |
| `ExpenseRepository.update`, `delete` | Corrects or removes it, if that register is still open |
| `PurchaseRepository.savePurchaseWithProducts` | `purchase` −, for the amount paid at once |
| `PurchaseRepository.addPayment` | `purchase` − |
| `PurchaseRepository.deletePayment` | Removes it, if that register is still open |

### Also changed

- **`PaymentRepository`**: `updatePayment` and `deletePayment` refuse the cash method, so the lock doesn't depend on the page.
- **`PaymentPage`, `PaymentForm`**: lock on Cash, and the name "Cash" is refused for others.
- **`OrderReturnFormPage`, `PurchaseCreatePage`, `PurchasePaymentForm`**: the payment field. The detail pages show it.
- **`Settings`, `SettingsPage`**: the section Features, an `AppLinkGroup` with On or Off at the end of the row. There is no `copyWith`, so `_save` must also pass the setting on. `_fillForm` runs whenever the settings change, so it must not replace unsaved text.
- **`SettingsRepository`**: saves only the on/off column.
- **`AppGuidePage`**: a `bottomBar` for the button, and its own title for the examples, because these are not one for each shop.
- **`SellPage`**: "Register is closed", and "Open since …" for an earlier day.
- **`MorePage`, routes, `AppRefreshService`, `translations.dart`** (both languages), `CLAUDE.md`.

---

## 5. Steps

Each step is one commit, and the app works after each one. **Steps 1 and 2 can be released alone.**

1. **Cash is fixed:** the column and the lock.
2. **Payment method** on refunds and supplier payments.
3. **Tables, setting and recording:** movements are saved while a register is open.
4. **Pages:** open, cash in / out, count, close, history, and the Sell page.
5. **Guide and Settings:** the guide with its button, and the section Features. Until then only a test build can turn it on.
6. **Sample shops** with one closed register, and `CLAUDE.md`.

**Order of the big features:** units released → **cash register** → stock movement and batches ([batch_stock_plan.md](batch_stock_plan.md)). Both plans change how sales, returns and purchases are saved, so don't build them at the same time.

---

## 6. Things to be careful with

- **No staff login:** the name is only typed, so it is no proof of who counted.
- **KBZPay with cash change:** if a customer transfers too much and gets change in cash, the app doesn't know. Staff use "Cash out" for it.
- **Staff can still add up the movements** and work out the amount before counting. Hiding the total only stops the easy way.

**Not included:**

- staff accounts and permissions
- more than one drawer at the same time
- counting by notes (5 × 10,000, 3 × 5,000)
- printing the closing report
- the account (which KBZPay number) for refunds and supplier payments

---

## 7. How to check

1. **Automatic tests**
   - the day from section 1: should be 68,700, short 200, KBZPay 40,000 apart
   - edit and delete an expense, a return and a supplier payment: the open register follows, a closed one doesn't change
   - a record with an older date, and one saved while closed, are not counted
   - a second cash method and a second open register are refused
   - a database from before this change opens, keeps all records and has its Cash marked
2. **`flutter analyze`** has no issues, and both languages have the same keys.
3. **On the emulator, register off:** Sell, Expenses, Returns and Purchases look like today, except for the new payment field.
4. **On the emulator, register on:** open with 10,000, sell in cash and KBZPay, add an expense, refund a sale, pay a supplier, count wrong, count again, close. Open again: 10,000 is suggested.
5. **Guide:** Settings → Cash register → Back leaves it off. Turn on → the Sell page asks to open. Turn off is refused while the register is open. Text typed in Settings before is still there.
6. **Next day:** leave it open, set the date one day later: "Open since …" appears.
7. **Look:** Burmese and English, small phone and tablet.

---

## 8. Texts of the guide

Please check the Burmese texts before step 5.

| Part | English | Burmese |
|---|---|---|
| **Title** | About the cash register | ငွေအံဆွဲ စာရင်းအကြောင်း |
| **Do you need it?** | | **သင့်ဆိုင်အတွက် လိုအပ်ပါသလား။** |
| Useful | Staff handle the money, or you want to check the drawer every day. | ဝန်ထမ်းများ ငွေကိုင်လျှင် သို့မဟုတ် ငွေအံဆွဲကို နေ့စဉ် စစ်ဆေးလိုလျှင်။ |
| Not needed | You are alone in the shop and don't count the drawer. | တစ်ယောက်တည်း ရောင်းပြီး ငွေအံဆွဲကို မရေတွက်လျှင်။ |
| **What does it mean?** | | |
| Opening cash | The money in the drawer before the first sale. | အဖွင့်ငွေ - ပထမဆုံး မရောင်းမီ ငွေအံဆွဲထဲရှိ ငွေဖြစ်သည်။ |
| Should be | Opening cash, plus the cash that came in, minus the cash that went out. | ရှိသင့်သောငွေ - အဖွင့်ငွေတွင် ဝင်လာသော ငွေသားကို ပေါင်းပြီး ထွက်သွားသော ငွေသားကို နုတ်ထားသည်။ |
| Difference | What you counted, minus what should be there. | ကွာခြားငွေ - ရေတွက်၍ရသော ငွေမှ ရှိသင့်သောငွေကို နုတ်ထားသည်။ |
| **How to use it** | | |
| 1 | In the morning, count the drawer and open the register. | မနက်တွင် ငွေအံဆွဲထဲရှိ ငွေကို ရေတွက်ပြီး စာရင်းဖွင့်ပါ။ |
| 2 | Sell and add expenses as usual. The app counts the cash. | ပုံမှန်အတိုင်း ရောင်းပြီး အသုံးစရိတ်များ ထည့်ပါ။ ငွေသားကို အက်ပ်က တွက်ပေးသည်။ |
| 3 | Use Cash in / out when money moves without a sale, such as small change. | အကြွေထည့်ခြင်းကဲ့သို့ အရောင်းမဟုတ်သော ငွေအတွက် ငွေသွင်း / ငွေထုတ် ကို သုံးပါ။ |
| 4 | In the evening, count the drawer again and close the register. | ညနေတွင် ငွေကို ပြန်ရေတွက်ပြီး စာရင်းပိတ်ပါ။ |
| **Good to know** | | |
| | You can sell only while the register is open. | စာရင်းဖွင့်ထားမှသာ ရောင်း၍ ရသည်။ |
| | KBZPay and WavePay are listed, but not counted as cash. | KBZPay နှင့် WavePay ကို ဖော်ပြသော်လည်း ငွေသားအဖြစ် မတွက်ပါ။ |
| | A closed register can't be changed. A refund for yesterday's sale counts today. | ပိတ်ပြီးသော စာရင်းကို ပြင်၍ မရပါ။ မနေ့က အရောင်းအတွက် ပြန်အမ်းငွေကို ယနေ့စာရင်းတွင် တွက်သည်။ |
| | For money the owner takes, add an expense of the type Drawing. | ဆိုင်ရှင်ယူသော ငွေအတွက် ကိုယ်ပိုင်သုံးစွဲငွေ အမျိုးအစားဖြင့် အသုံးစရိတ် ထည့်ပါ။ |
| **Buttons** | Turn on / Turn off | အသုံးပြုမည် / အသုံးမပြုတော့ပါ |

The button says "အသုံးပြုမည်" (use it) and not "ဖွင့်မည်" (open), because "ဖွင့်" is also the word for opening the register in the morning.

**Examples** (chips):

| | Normal day | Money missing | With KBZPay |
|---|---|---|---|
| Opening cash | 10,000 | 10,000 | 10,000 |
| Cash sales | 85,000 | 85,000 | 50,000 |
| Cash expenses | −5,000 | −5,000 | 0 |
| **Should be** | **90,000** | **90,000** | **60,000** |
| Counted | 90,000 | 89,500 | 60,000 |
| **Difference** | **0** | **−500** | **0** |
| Tip | | Look for an expense that nobody typed in. | KBZPay 40,000 is not in the drawer. |
