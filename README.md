# TrackBU (TrackBudget)

Personal Android expense, 4-bank-account, investment, and monthly budget tracker built with **Flutter** and local **SQLite** storage (no server required).

## Features (v1)
- **4+ Bank Accounts:** Tag every transaction with the bank account used and track live calculated balances.
- **4 Accounting Types:** Income, Expense, Investment (Mutual Funds/Stocks kept separate from expenses), and Self-Transfer (Bank A -> Bank B).
- **Monthly Budgets:** Overall monthly spending limit + per-category budgets with Green/Amber/Red status bars.
- **Where Money Is Going:** Monthly donut chart and category breakdown.
- **Offline & Private:** Stored in local SQLite on your phone, with **CSV Export** and **JSON Backup/Restore**.

## How to Get Your `.apk` Using GitHub Actions (No Local Android SDK Needed)
1. Create a new repository on GitHub (e.g., `TrackBU`).
2. Push this folder (`d:\Bhavya\Projects\TrackBU`) to your GitHub repository.
3. Open your repository on GitHub and click the **Actions** tab.
4. Open the latest **Build TrackBU Android APK** workflow run.
5. Once it finishes with a green checkmark, scroll to **Artifacts** and download **TrackBU-apk**.
6. Unzip the downloaded file to get `app-release.apk`, copy it to your Android phone, and install it.
