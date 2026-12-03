# E-Commerce Business Intelligence Dashboard (Olist) – PostgreSQL + Power BI

Individual project by **KLKRISHNA** | Submission date: 8 Dec 2026

## About
A 3-page Power BI dashboard built on the Olist Brazilian E-Commerce dataset (2016–2018), with the data stored in PostgreSQL.
All money values are in **BRL (Brazilian Real)**. The data is historical, so results do not describe current company performance.

Dataset: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

## Dashboard pages
1. Sales Overview
2. Product & Customer Analysis
3. Payment, Delivery & Customer Satisfaction

## Repository contents
| File | Description |
| --- | --- |
| `olist_ecommerce_analytics.sql` | Table creation, foreign keys, checks and 14 SQL practice queries |
| Power BI file (`.pbix`) | Power BI report connected to PostgreSQL |
| Screenshots | 3 dashboard pages and the relationship diagram |
| Project report | Dataset, steps followed, key findings, limitations |
| Presentation (`.pptx`) | Key findings |

## Tools used
PostgreSQL, pgAdmin, Power BI Desktop

## How to reproduce
1. Download the dataset from Kaggle and extract the CSV files.
2. Create a database named `ecommerce_analytics` in pgAdmin.
3. Run Part A of the SQL file, then import each CSV with pgAdmin Import/Export.
4. Run the checks and foreign keys (Parts C and D).
5. Open the `.pbix` in Power BI Desktop and refresh the PostgreSQL connection (`localhost`, port `5432`).

## Notes
- Raw CSV files are not uploaded (large size); download them from Kaggle.
- Average Order Value = Total Product Sales ÷ distinct orders.
- A late order is one where the delivered date is later than the estimated delivery date.
- No profit or margin is calculated, as the dataset has no cost data.
