# Home-Service Demand Analytics Data Warehouse

<img width="1376" height="768" alt="Gemini_Generated_Image_rktatorktatorkta" src="https://github.com/user-attachments/assets/6ea2b973-b598-482e-9ed3-6fb2c35807ab" />


## 📋 Project Overview
This project delivers a robust, automated analytics data warehouse that tracks and evaluates consumer demand trends in the United States home-services sector. By analyzing search volume trends, the platform answers critical business questions regarding seasonal demand fluctuations, regional market expansion opportunities, and shifting consumer intent.

## 💼 Business Problem
Navigating operational scaling, inventory management, and capital allocation in the home-services industry requires reliable, macro-level market signal tracking. 

This platform translates search data into actionable insights for:
* **Service Businesses:** To optimize regional staffing schedules and anticipate seasonal demand spikes.
* **Investors:** To identify high-growth geographic regions and target high-yield market sectors.
* **Franchisors:** To evaluate territory viability and support evidence-based expansion models.
* **Market Researchers:** To analyze broader real estate and economic indicators using consumer intent data.

## 📊 Data Source
* **Origin:** Google Trends data programmatically harvested via the `Pytrends` API.
* **Volume:** 94,521 total structured rows.
* **Dimensions:** 8 distinct home-service industry categories across 51 US geographic regions (all 50 states plus Washington, D.C.).
* **Timeline:** Weekly historical data tracking from December 27, 2020, to December 28, 2025.

## 🏗️ Database Architecture
The data infrastructure implements a structured, modular three-layer warehouse schema:
1. **Raw Layer (Source Import):** The initial ingestion layer storing unaltered data payloads straight from API extraction.
2. **Staging Layer (Typed & Cleaned):** The transformation layer where data schemas are strictly enforced, types casted, and anomalies cleaned.
3. **Analytics Layer (Star Schema):** The production-ready layer optimized using a star schema design and exposed through 6 targeted reporting views.

## ⚙️ Setup Instructions
To deploy and reproduce this database infrastructure from scratch, please follow the sequential configuration steps documented in **Section 3** of this repository.

## 📈 Key Outputs
The analytical layer hosts 6 specialized reporting views engineered for downstream business intelligence:
* `view_national_trends`: Aggregate weekly search interest across the entire United States.
* `view_regional_growth`: Year-over-year market demand growth metrics segmented by specific US states.
* `view_category_distribution`: Market share and interest distribution percentages for the 8 core service categories.
* `view_seasonal_peaks`: Predictive annual high and low demand windows designed for operational resource planning.
* `view_geo_ranking`: A performance leaderboard ranking geographic regions by consumer engagement and intent.
* `view_historical_forecast`: Projections and trajectory baselines derived from the 5-year historical timeline.

## 🔌 Downstream Tools
The database reporting views are fully optimized for direct connection to standard data analytics and business intelligence stacks:
* **Power BI:** Connect natively to build interactive executive dashboards, heat maps, and geospatial visualizers.
* **Excel:** Link tables via Power Query for ad-hoc analytical modeling, fast pivoting, and quick charting.
* **Python:** Stream data directly into pandas DataFrames via SQLAlchemy or dedicated drivers for advanced statistical forecasting.

