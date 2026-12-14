# Masarefi V5 · Installation and use

[Home](../README.md) · [العربية](USAGE.ar.md) · [Release history](../CHANGELOG.md) · [Illustrated guide in Arabic](../archive/Masarefi-5-Guide.pdf)

[First install](#pair) · [Upgrade](#upgrade) · [Entries](#entries) · [Calculations](#numbers) · [Help](#help)

The Telegram interface uses Iraqi Arabic. The table below translates the most useful buttons. All financial actions are ledger entries. The bot cannot transfer money, collect an invoice from a client or cancel a service with a provider.

## Try the interface

Download [the standalone demo](../archive/Masarefi-5-demo.html) and open it in your browser. It has a sample wallet, obligations, work income and upcoming fees. Reload to reset it. Use the source below for the real bot.

<a id="pair"></a>

## First installation

Go to [the upgrade steps](#upgrade) if your **Floosi Mobile or Masarefi** project already confirms that your account is paired. The original Python bot and spreadsheet-bound Google version are separate implementations. Their data does not migrate automatically.

1. Create a bot in [BotFather](https://t.me/BotFather). Use a token that is not being polled by another program and has no existing webhook. If a token has ever been exposed, revoke it and replace it in the private project.
2. Create a private project in [Google Apps Script](https://script.google.com/home). Use desktop mode in a phone browser if needed. Replace the contents of `Code.gs` with [Floosi Mobile](../archive/Floosi-Mobile.txt) and save.
3. Open **Project Settings → Script Properties**. Add `BOT_TOKEN` there. Keep it out of source control, screenshots and logs.
4. Review the code and the requested Google permissions, then run `setupMobile`. The script creates its ledger and a polling trigger. Open the private link from the execution log within ten minutes and press **Start** from your Telegram account. Wait for the pairing confirmation. Keep the log private.
5. Continue in the **same project**. The V5 installer reads the paired bot, owner and spreadsheet properties.

<a id="upgrade"></a>

## Install or upgrade V5

1. Complete or cancel pending input. Keep a private backup of the code and spreadsheet. Stop entering transactions until deployment finishes.
2. Replace all of `Code.gs` with [the complete V5 script](../apps-script/Code.gs), save and run `setupV5`. Do not paste multiple versions together. The installer checks sheet headers and makes in-file copies of the ledger and existing events sheet on first upgrade.
3. For your **first** web deployment, choose **Deploy → New deployment → Web app**. For an **existing** deployment, choose **Deploy → Manage deployments → Edit → New version → Deploy** to keep the same URL.
4. The Telegram endpoint needs anonymous HTTPS access. The current design uses **Execute as Me** and **Who has access → Anyone**. This publishes a web endpoint that executes under your account. Keep the spreadsheet and editor private. If your organization disallows this setting, polling can handle text messages, but the embedded web interface requires a reachable deployment.
5. Set `WEB_APP_URL` in Script Properties to the web app URL ending in `/exec`, with no query string. Run `enableFast` after deploying. Send `/start`, tap **سرعة** and verify **Webhook**. Compare your previous balance and latest records before adding more entries.
6. If a link expires, request a fresh button. Each launch link is single-use for two minutes. The editing session lasts 20 minutes. A new editing session replaces the old one. Keep these links private.

<a id="entries"></a>

## Recording money

| Button | Meaning | How to use it |
|---|---|---|
| صرف / إيداع | Expense / deposit | Choose amount, reason, wallet and date. You can also send `-5000` or `+100000` and answer the prompt. |
| العمليات / المحذوفات | Transactions / trash | Select a record, inspect the amount and date, then edit, delete, or restore. For a linked payment, delete the incorrect payment and enter the correct amount in its original register. |
| شغلي / مستحقاتي | Work / unpaid fees | Use the same type and project label for related income and costs. Enter unpaid fees once, set a due date and collect in installments or in full. |
| الديون | Debts | **إليّ** means someone owes you. **عليّ** means you owe someone. Creating the debt itself leaves the wallet unchanged. Settling it updates the wallet. |
| الاشتراكات | Subscriptions | Enter the first unpaid date. Register an actual payment once. The next outstanding period then becomes due. Stopping tracking leaves history intact. |
| المحافظ | Wallets | Select the default IQD wallet, transfer between wallets, or review balances. Internal transfers are excluded from income. |

Never post a second signed entry for a payment you already recorded through a button. Keep the raw sheet rows in their original order because V4 and V5 use row positions to identify and link records. Filter in the interface. If confirmation is interrupted, check the ledger before retrying.

<a id="numbers"></a>

## Reading the V5 numbers

- **المتاح للصرف · Available to spend** takes total wallet value and subtracts unpaid subscriptions, debts payable through today plus 29 days, arrears and reserved savings. Undated debts you owe are included by default. Under **تعديل الحجز** switch this off or override the current savings goal with a fixed amount. Set it to zero if those savings already sit outside the wallets. A positive remainder divided by 30 and rounded down is the daily suggestion. A negative remainder shows the shortfall.
- **التحليل · Analysis** compares two seven-day windows and shows month totals with comparable elapsed periods, the largest categories and net work income after costs. Recurring descriptions appear after three separate days in the last 90 days. Incoming payments default to work income unless classified otherwise. Start a personal deposit description with **شخصي**.
- **التنبيهات · Alerts** are checked daily from 09:00 Baghdad time. They cover renewals three days ahead, overdue or due fees, subscriptions and debts, a spending increase of at least 25% with sufficient history, and low available funds. The runway estimate excludes linked debt and subscription payments. The nightly summary is a separate setting.
- **توزيع الدخل · Allocation** suggests 50% for expenses, 20% for savings, 20% for work and 10% for emergencies. Edit the four whole percentages to total 100. Suggestions leave cash and savings unchanged.
- **التقويم المالي · Calendar** uses green for receipts, red for expenses, gold for subscriptions, purple for debts and blue for unpaid fees. A paid obligation is replaced by its actual cash entry on the payment date.
- **الاشتراكات · Subscription costs** use a manually entered exchange rate. Enter USD amounts with up to two decimal places. New estimates use the latest rate while recorded payments keep the transaction rate. Annual cost assumes active subscriptions continue for a full year. Monthly cost is that estimate divided by twelve.

<a id="help"></a>

## Troubleshooting and privacy

Use `checkSpeed` in Apps Script to diagnose reception. If needed, run `usePolling` to return to periodic checks. After correcting the published version and URL, run `enableFast` again. Keep only one receiver for a token. Telegram and Google quotas affect delivery times.

The optional media feature needs a Gemini key and model in private properties. Confirming analysis sends the selected media to that provider. Avoid uploading sensitive financial documents. A weekly backup can create an additional private Google spreadsheet. Monitor access to those copies.
