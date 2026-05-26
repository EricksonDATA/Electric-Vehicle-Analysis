EV Adoption in the Philippines — SQL Analysis Project
Exploring how gasoline price fluctuations influence electric vehicle purchases across Philippine regions (2022–2026)

Dataset Disclaimer

This project uses AI-generated synthetic data.
The datasets were programmatically created using Python to simulate realistic conditions in the Philippine EV market. They are not sourced from any real government database, LTO records, or official survey.
However, the simulation was grounded in real-world references:

EV models and prices reflect actual vehicles available in the Philippine market (BYD, MG, GAC Aion, Hyundai, etc.)
Fuel price behavior mirrors documented DOE pump price history, including the 2022 Russia-Ukraine spike (₱75–83/L) and the secondary 2023–2024 Middle East tension spike
Regional income weights are based on PSA (Philippine Statistics Authority) Family Income and Expenditure Survey patterns
Regional distribution reflects actual urbanization levels (NCR, CALABARZON, Central Luzon as dominant regions)

Purpose: This project was built to practice and demonstrate SQL data analysis skills — exploratory analysis, correlation analysis, window functions, and data cleaning — using a realistic and relatable Philippine context.

Exploratory Analysis 
Answers the broad questions:

- Which regions buy the most EVs?
- What brands and vehicle types dominate?
- How do purchases trend month over month?
- What is the charger-to-EV infrastructure gap per region?

Fuel Price Correlation 
The core analytical question of this project:

- Does a fuel price spike trigger more EV purchases?
- Labels three price periods: Normal, Spike 1 (Russia-Ukraine Mar–Aug 2022), Spike 2 (Middle East Oct 2023–Feb 2024)
- Computes a Pearson correlation coefficient per region using raw SQL (no external tools)
- Fuel price quartile analysis — higher price quartiles consistently yield more purchases

Key Findings

- E-motorcycles dominate at 83.6% of all EV purchases, reflecting the Philippines' motorcycle-heavy commuter culture
- NCR accounts for 33.3% of all purchases — the highest of any region
- August 2022 ranks #1 for both highest fuel price (₱81.19/L) and highest purchase volume (256 units) — the clearest single data point for the fuel price → EV adoption hypothesis
- 7 of 17 regions show a strong positive Pearson correlation (r > 0.5) between monthly fuel prices and EV purchases; NCR leads at r = 0.74
- NCR has the worst infrastructure gap at 13.9 EVs per charger installed — the most urgent region for charging network investment
- Higher fuel price quartiles produce proportionally more purchases — Q4 (highest prices) averages 40% more monthly purchases than Q1 (lowest prices)
