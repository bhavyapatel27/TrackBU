# TrackBU (TrackBudget)

Personal & Multi-User Expense, Bank Account, Investment, and Monthly Budget Tracker built with **Flutter** and **Supabase (PostgreSQL + Auth + Row-Level Security)**.

## Features (v2.0)
- **Supabase Cloud Database & Multi-User Auth:** Each user signs up/in with Email & Password and has isolated rows (`user_id` + Postgres Row-Level Security) in `profiles`, `banks`, `categories`, and `transactions`.
- **Guided 3-Step First-Time Setup:** Add Bank 1 -> Create Category & Individual Monthly Budget -> Add Income Category & First Income.
- **4 Accounting Types:** Income, Expense, Investment (Mutual Funds/Stocks separate from expenses), and Self-Transfer (unlocked when 2+ banks exist).
- **Security & Privacy:** Optional Biometric / Device PIN App Lock and Privacy Eye Toggle (`₹ ••••`).
- **PC Inspection & Backups:** View live tables in the Supabase Dashboard Table Editor, or export CSV / JSON backups anytime.

## Download `.apk`
Go to [Releases](https://github.com/bhavyapatel27/TrackBU/releases) and download the latest `TrackBU-v*.apk`.
