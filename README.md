# Real Estate Market & Transaction Analysis | SQL + Power BI

A business-focused analysis of property listings, city-level housing market indicators, affordability and agent performance across six US city markets from 2019 to 2023.

> **Scope note:** The supplied property file contains one row per property, a current status and an asking price. It does not contain a transaction date, a verified sale price or a deal-level transaction history. This project therefore analyses the property portfolio and market indicators; it does not calculate time-based completed sales, realized transaction prices, company revenue or investment returns.

## Project overview

Real estate decisions depend on more than the price of an individual property. Developers, brokers and investors also need to understand differences between locations, housing demand, new construction, rental conditions, affordability and the quality of the information used to make decisions.

This project brings together three datasets and uses MySQL and Power BI to answer two connected questions:

1. **How do city-level home-price, rental, demand, construction, investor-activity and affordability indicators differ across six markets and change from 2019 to 2023?**
2. **What does the available property portfolio look like by city, neighbourhood, property type and current status, and what does the separate agent dataset tell us about reported agent activity?**

The analysis is designed to support market monitoring, portfolio review, pricing research and better questions for future investment decisions. It is descriptive rather than predictive.

## Business problem

A real estate business may need to decide which markets deserve closer attention, how to compare its property portfolio with wider market conditions, which property categories have different asking-price profiles, and where affordability or construction trends may affect its product strategy.

The supplied data is not a full transaction system, so the project cannot identify the most profitable locations or prove which agents generated specific property sales. The business problem addressed here is narrower and evidence-based:

**How can property-level portfolio information and city-level market indicators be combined to identify meaningful differences in market conditions, asking-price patterns, housing supply and affordability—while making the limits of the available data clear?**

## Business objectives

- Compare city-level average home-price and rental indicators over 2019–2023.
- Identify differences between cities in average price, housing demand, investor activity and new-construction indicators.
- Describe the property portfolio by city, neighbourhood, property type and current status.
- Compare average property asking prices and sizes across property types.
- Review construction indicators alongside demand and investor-activity measures.
- Compare the supplied price-to-income ratios across income brackets.
- Summarize reported agent experience, closures and ratings without attributing them to individual properties.
- Check data quality and distinguish reliable measures from results that need correction.

## Data overview

The uploaded source files contain three datasets:

| Dataset | Rows in uploaded CSV | Grain | Main fields |
|---|---:|---|---|
| Properties & Transactions | 20,000 | One row per property; `Property_ID` is unique | Type, City, Neighborhood, Size_SqFt, Bedrooms, Bathrooms, Year_Built, Listing_Price, Rental_Price, Status |
| Market Trends & Economic Indicators | 120 | One row per City × Year × Income_Bracket; 30 distinct City-Year pairs | Avg_Home_Price, Avg_Rent_Price, Housing_Demand_Index, Unemployment_Rate, Interest_Rate, New_Construction_Count, Investor_Activity_Score and affordability fields |
| Agents & Clients | 5,000 | One row per agent; `Agent_ID` is unique | Experience_Years, Total_Sales_Closed, Total_Rentals_Closed, Agent_Rating |

The six cities are Chicago, Los Angeles, Miami, New York, San Francisco and Seattle. The market dataset covers 2019–2023 and four household income brackets.

### Data-grain and relationship notes

- `Property_ID` identifies a property. The property table has no transaction date and no separate transaction/deal key.
- The market table has four rows for each City-Year, one for each income bracket. City-year indicators such as average home price, rent, demand, interest rate, construction and investor activity are repeated across those four rows. Aggregate these measures once per City-Year when summing or counting them. Keep the income-bracket grain for affordability analysis.
- The affordability fields are shared across cities for the same Year and Income_Bracket. They are not city-specific affordability observations.
- The agent table has no `Property_ID`, transaction ID or buyer/client columns. It is a separate agent-level dataset and cannot be joined to individual property outcomes.
- The Power BI model uses a City dimension to filter the property and market tables. The agent table remains a separate analytical population because there is no supported relationship key.

## Data quality assessment

The checks below were independently run against the three uploaded CSV files.

| Check | Properties | Market Trends | Agents |
|---|---:|---:|---:|
| Raw rows | 20,000 | 120 | 5,000 |
| Unique key count | 20,000 Property_IDs | 120 City-Year-Income_Bracket combinations | 5,000 Agent_IDs |
| Exact duplicate rows | 0 | 0 | 0 |
| Missing values of note | Type: 600 (3.0%); Size_SqFt: 360 (1.8%); Listing_Price: 400 (2.0%) | 0 | 0 |

The uploaded property file has no duplicate Property_IDs. The non-missing Listing_Price values range from approximately $100,056 to $1,999,985; property sizes range from 500 to 4,999 square feet. High-end values should be reviewed in context rather than automatically treated as errors.

### Important validation issue

The SQL results and Power BI screenshots report **19,246 property rows**, while the uploaded source CSV contains **20,000 rows**. The figure 19,246 exactly matches the number of source rows with both `Listing_Price` and `Size_SqFt` populated. This suggests that the SQL/Power BI version may have excluded records missing either field, but the supplied SQL script does not document such a filter. The result document also reports zero missing values, which does not match the raw CSV.

This difference must be reconciled before the PBIX and query outputs are presented as a validated final dataset. The property count and status totals in the dashboard should be refreshed from the agreed 20,000-row source or the exclusions should be explicitly documented.

## Data cleaning and transformation

The SQL script includes the following actions or attempted actions:

- Checking row counts, missing fields, repeated property keys and unusually high prices or property sizes.
- Displaying missing or blank property types as `Other` in grouped analysis.
- Filling missing prices and sizes using the average within City and Type.
- Checking repeated property IDs with `ROW_NUMBER()`.
- Reviewing high-end values and attempting to cap the upper 1%.

There are implementation differences to resolve before describing these actions as a completed cleaning pipeline:

1. The query comments and results document refer to median imputation, but the SQL uses `AVG()`, which is mean imputation.
2. The `CASE` expression groups missing Type values as `Other` in a query; it does not update the underlying Type column.
3. The City-and-Type imputation join uses equality on Type. SQL NULL values do not match one another, so rows with missing Type may not receive the intended price or size imputation.
4. The duplicate-delete query deletes by Property_ID after identifying `ROW_NUMBER() > 1`. If duplicated IDs ever exist, the `IN` condition can delete every row for that ID, including the row intended to be retained. The uploaded raw file currently has unique Property_IDs, so no deletion is needed.
5. The outlier update assigns `AVG(Listing_Price) * 2.5` for the city to the top 1% by `PERCENT_RANK()`. This is not a 99th-percentile cap. In the uploaded data, that calculated value is above the observed maximum in every city, so the update would raise the selected high prices rather than cap them.

The current README therefore reports the raw data quality and does not claim that the SQL cleaning steps have all been successfully applied.

## Example SQL patterns

The following examples show how to preserve the City-Year grain in the supplied Market Trends table. They are safe analytical SELECT patterns; they do not modify source data.

###  Year-over-Year price fluctuations and current prices per city?

```with City_Yearly_Trends as (
select Year , 
city , sum(Avg_Home_Price) as current_price,
lag( sum(Avg_Home_Price) ) over(partition by  city  order by year) as Previous_Year_price
from final_market_trends
group by  Year , 
city)

select year , city , current_price,
concat(round((current_price - previous_year_price) / previous_year_price * 100 ,2),'%')as Price_Change_Percentage
from City_Yearly_Trends
where Previous_Year_price is not null 
order by  Year , 
city;
```

### Compare average home prices  at different interest rate levels to understand pricing sensitivity.

```with Intrst_Rate_Summary  as (
select 
Interest_Rate , 
avg(Avg_Home_Price) as Avg_listing_Price 
from final_market_trends 
group by Interest_Rate 
) 
select Interest_Rate , 
 Avg_listing_Price  ,
 concat(
 round(
 ((Avg_listing_Price - lag(Avg_listing_Price ) over(order by Interest_Rate) ) 
 / lag(Avg_listing_Price ) over(order by Interest_Rate) * 100 ),2),'%') as percentage_Change 
 from Intrst_Rate_Summary 
 order by Interest_Rate ;
```

### Which buyer segments are most active in the real estate market, and how do their preferences change over time?

```with combined_segments as (
select 
Year , 
'Investor' as Buyer_Type , 
round(sum(Investor_Activity_Score),2) as Total_Activity , 
round(avg(Avg_Home_Price),2) as Average_Purchase_Price 
from final_market_trends
group by year 

union all 

select
year , 
'first Time Buyer ' as Buyer_Type, 
round(sum(Housing_Demand_Index),2) as Total_Activty , 
round(avg(Avg_Home_Price),2) as Average_Purchase_Price
from final_market_trends
group by Year 
) 
select 
year , Buyer_Type , 
Total_Activity , Average_Purchase_Price , 
concat(
round(
((Total_Activity - lag(Total_Activity) over(partition by Buyer_Type order by Year ))
/ lag(Total_Activity) over(partition by Buyer_Type order by Year ) *100 ),2),'%') as YoY_Change
from combined_segments
order by year,Buyer_Type  ;
```

## SQL analysis

The SQL work is organized around the following business areas:

| Analysis area | Business question |
|---|---|
| Data exploration and quality | Are property keys unique, what values are missing, and which prices or sizes need review? |
| Market trends and pricing | How do city-level home-price indicators change from 2019 to 2023, and how do property asking prices differ by type? |
| Geographic comparison | Which cities have higher average price, demand, rental, construction and investor-activity indicators? |
| Buyer and affordability context | Which supplied income brackets have higher price-to-income ratios? |
| Housing supply | How do new-construction indicators vary by year and city? |
| Agent context | What are the reported sales, rental closures, experience and ratings across the agent population? |

The SQL script uses aggregations, `GROUP BY`, conditional expressions, CTEs, `LAG()`, `PERCENT_RANK()`, `ROW_NUMBER()` and ranking functions.

### SQL results that need correction

- Several queries use `SUM()` for city-year market measures that are repeated across four income-bracket rows. This multiplies `Avg_Home_Price` and `New_Construction_Count` by four. Use one row per City-Year (for example, a distinct City-Year CTE) before summing or comparing these measures.
- The city-year `current_price` query sums the repeated home-price indicator. The year-on-year percentage remains the same because both years are multiplied by four, but the displayed price level is not valid. Use `AVG()` or `MAX()` after reducing the data to one row per City-Year.
- The city demand query uses `MAX(Housing_Demand_Index)`, which returns the highest observed year, not the five-year average city demand used in the executive presentation. Label the measure precisely or calculate the intended average.
- The SQL segment query labels `Housing_Demand_Index` as “First Time Buyer” activity. There is no first-time-buyer field or buyer-level table, so this label is unsupported and should be removed.
- Mortgage interest and home-price comparisons are descriptive co-movements. They do not establish that interest-rate changes caused price changes.

## Key market findings

All market figures below use one observation per City-Year (30 observations), rather than counting the four repeated income-bracket rows four times.

### 1. The market price indicator moved unevenly

| Year | Average home-price indicator | Year-on-year change |
|---|---:|---:|
| 2019 | $786,176 | — |
| 2020 | $614,477 | -21.8% |
| 2021 | $491,518 | -20.0% |
| 2022 | $859,155 | +74.8% |
| 2023 | $549,804 | -36.0% |

**Interpretation:** The five-year series does not show a steady upward trend. The 2022 increase was followed by a 36.0% decline in 2023.

**Business implication:** A single recent year should not be treated as a stable long-term market direction.

**Recommendation:** Review local city indicators over multiple years and combine price information with demand, rent and construction data before prioritizing a market. These five annual observations are descriptive and are not a forecast.

### 2. City market profiles differ by indicator

| City | Average home-price indicator | Average demand index | Average investor-activity score | Five-year construction indicator total |
|---|---:|---:|---:|---:|
| San Francisco | $830,678 | 162.35 | 3.64 | 2,539 |
| Miami | $824,967 | 117.80 | 4.57 | 2,523 |
| Chicago | $721,928 | 129.52 | 5.01 | 2,684 |
| Seattle | $566,787 | 122.11 | 4.54 | 3,151 |
| New York | $530,707 | 98.63 | 3.12 | 1,961 |
| Los Angeles | $486,287 | 105.20 | 5.13 | 3,424 |

**Interpretation:** San Francisco leads the supplied average home-price and demand indicators. Los Angeles has the highest investor-activity score and the largest five-year construction total, despite having the lowest average home-price indicator in this table.

**Business implication:** “Best market” depends on the question. A city with higher demand is not automatically the city with the highest investor activity or construction.

**Recommendation:** Use a balanced city scorecard with price, demand, rent, investor activity and construction. Treat the indicators as screening information, not proof of expected returns.

### 3. Construction indicators peaked in 2020

| Year | Sum across six City-Year observations |
|---|---:|
| 2019 | 3,879 |
| 2020 | 5,461 |
| 2021 | 2,504 |
| 2022 | 2,193 |
| 2023 | 2,245 |

The 2023 indicator is 58.9% below the 2020 peak. Los Angeles has the largest five-year city total (3,424), followed by Seattle (3,151). New York has the smallest total (1,961).

**Business implication:** Construction activity changed materially over the period and is worth monitoring alongside demand and portfolio availability.

**Recommendation:** Review local supply signals with demand and property availability before making development or market-entry decisions. The dataset does not establish that construction caused the observed home-price changes.

### 4. Affordability pressure differs across the supplied income brackets

| Income bracket | Average supplied price-to-income ratio |
|---|---:|
| $50k–$75k | 5.54x |
| $75k–$100k | 5.97x |
| $100k–$150k | 6.48x |
| $150k+ | 5.87x |

**Interpretation:** The $100k–$150k bracket has the highest average ratio in the supplied affordability fields. The pattern is not a simple progression where every lower income bracket has a higher ratio.

**Business implication:** The supplied indicators can help frame questions about price points and product mix, but they do not identify actual buyers or households in the property file.

**Recommendation:** Use the ratios as a market-level prompt for further affordability research. Before targeting buyer groups or changing products, validate with buyer-level, financing and local income data. Any “moderate” or “severe” labels should be identified as project-defined thresholds, not a universal affordability standard.

### 5. Property status is a portfolio snapshot, not a sales funnel

| Current status | Properties | Share of 20,000 records |
|---|---:|---:|
| Sold | 9,906 | 49.5% |
| Rented | 8,027 | 40.1% |
| Available | 2,067 | 10.3% |

**Interpretation:** The raw file is weighted toward properties marked Sold or Rented, with about one in ten marked Available.

**Business implication:** Status counts describe the portfolio's recorded status mix. Without status dates, listing history or lead data, they do not measure a conversion rate or the time taken to sell or rent.

**Recommendation:** Use these counts for a portfolio snapshot. Add status-change dates, listing dates, offer dates and close dates to build a genuine sales or rental funnel.

### 6. Average asking prices are close across property types

| Property type | Records | Average asking price | Average size |
|---|---:|---:|---:|
| Townhouse | 4,845 | $1,057,441 | 2,739 sq ft |
| Other / missing type | 600 | $1,054,752 | 2,657 sq ft |
| Apartment | 4,953 | $1,046,022 | 2,768 sq ft |
| Condo | 4,765 | $1,044,902 | 2,756 sq ft |
| House | 4,837 | $1,034,219 | 2,787 sq ft |

The difference between the highest and lowest type-level average asking price is about 2.25% of the lower figure.

**Interpretation:** Property type alone provides limited separation in average asking price in this dataset.

**Recommendation:** Compare property type alongside city, neighbourhood, size and other available property characteristics. The values are asking prices, not completed sale prices.

### 7. Agent metrics describe a separate population

The agent file contains 5,000 agents. The mean experience is 14.9 years, mean rating is 4.00/5, mean reported sales closed is 249.1 per agent and mean reported rentals closed is 149.3 per agent. The sums of the agent-level counters are 1,245,717 sales and 746,625 rentals.

**Interpretation:** These are agent-level reported closure counters. They are not verified unique property transactions in a defined reporting period.

**Recommendation:** Use the file for agent-population benchmarking only. To evaluate agent contribution to property outcomes, add a deal-level table containing Agent_ID, Property_ID, transaction ID, transaction date and realized sale or rental value.

## Project files

- [Data dictionary](documentation/Data_Dictionary.docx)
- [SQL questions and recorded query outputs](documentation/SQL_Stages_Questions_Query_Output.docx) — supplied output document; review the count and repeated-grain caveats in this README before relying on its totals.
- [MySQL analysis script](sql/Real_Estate_Market_Transaction_Analysis.sql)
- [Power BI dashboard](powerbi/Real_Estate_Market_Trend_Dashboard.pbix)
- [DAX measures and KPI definitions](powerbi/DAX_Measures_and_KPIs.md)
- [Executive presentation](presentation/Real_Estate_Market_Executive_Presentation.pptx)

## Power BI dashboard: four pages from market questions to business decisions

The Power BI report contains four pages. Each page is designed to answer a different management question. The screenshots below are the four dashboard-page captures supplied for this project.

> **Screenshot version note:** The screenshots were supplied before the latest PBIX revision (`Real_Estate_Market Trend Dashboard(3).pbix`). The latest PBIX reportedly includes updated KPI wording, including **Avg Income-Bracket Median** and **Sold Status Share %**. The screenshots may still show the earlier labels. Refresh these four images from the final PBIX before public release so the README and dashboard display the same definitions.

### Page 1 — Real Estate Market & Pricing Overview

![Real Estate Market & Pricing Overview](dashboard_screenshots/Real_Estate_Market_Pricing_Overview.webp)

**Business problem this page addresses:**

How do the six city markets differ in their price and rental indicators, and what does the current property portfolio look like by city and neighbourhood?

| Visual / KPI | What it means | Business insight from the supplied data | Business recommendation and decision supported |
|---|---|---|---|
| Total Properties | Counts property records currently included in the report. | The raw CSV has 20,000 properties, while the screenshot's Power BI total is 19,246. The report count therefore does not yet reconcile to the source file. | Reconcile the missing 754 records before using this KPI in a management report. Decide which source population is the approved baseline. |
| Average Market Home Price | Averages city-year home-price indicators from the Market Trends table; it is not the mean asking price of individual properties. | Across 30 distinct City-Year observations, the overall mean is approximately $660K. | Use this as a broad market context measure. Do not describe it as realized sale price or as the average price of the portfolio. |
| Average Monthly Rent | Averages city-year rent indicators. This is separate from property-level Rental_Price. | The market-level monthly rent indicator averages about $3.07K across the 30 City-Year observations. | Compare this with property-level rent only after making the difference in source and grain clear. |
| Mortgage Interest Rate | Shows the annual rate indicator in the market dataset. | The supplied series rises from 3.5% in 2019 to 5.5% in 2023. | Monitor rates alongside local prices and demand. Do not claim the rate changes caused price movement. |
| Home Price & Interest Rate by Year | Compares the annual average home-price indicator with the common annual mortgage-rate series. | The price indicator fell in 2020 and 2021, rose sharply in 2022, then declined in 2023 (about -36.0% year on year). The movement is not a steady growth trend. | Use a multi-year market-cycle view when discussing pricing and expansion; avoid extrapolating one rebound into a forecast. |
| Average Home Price by City | Ranks the five-year average city-level home-price indicator. | San Francisco (about $831K) and Miami (about $825K) are highest; Los Angeles (about $486K) is lowest in this comparison. | Compare price level with demand, investor activity and supply on Page 2 before prioritizing a city. A higher average price alone does not mean a better investment. |
| City & Neighborhood Property Matrix | Breaks the property portfolio into city/neighbourhood with status counts and property-level asking-price, rent and size measures. | The raw property portfolio is broadly distributed across six cities. Status counts show the current recorded portfolio mix, not a time-based sales funnel. | Use the matrix to identify where the portfolio is concentrated and compare asking-price profiles. Investigate the 19,246-versus-20,000 row mismatch and validate the matrix totals before operational use. |

**Management decision supported:** Establish a consistent market and portfolio baseline, choose which cities or neighbourhoods need closer pricing review, and decide which data-quality differences must be resolved before acting.

**Important reading notes:** `Listing_Price` is an asking-price field. `Status` is a current property status. The property table has no transaction date, so this page cannot show sales growth over time. A Year slicer must not be interpreted as filtering property sales by year unless a valid property date field is added.

### Page 2 — Buyer Behaviour, Housing Supply & Demand

![Buyer Behaviour, Housing Supply & Demand](dashboard_screenshots/Supply_and_Demand.webp)

**Business problem this page addresses:**

Which cities combine stronger housing demand with different price levels, property-type profiles, investor-activity scores and construction levels?

| Visual / KPI | What it means | Business insight from the supplied data | Business recommendation and decision supported |
|---|---|---|---|
| Housing Demand Index | Averages the housing-demand indicators after respecting the City-Year grain. | San Francisco has the highest five-year average demand index (about 162.35), while Los Angeles is lower (about 105.20). | Use demand as one market-screening indicator. Validate with actual enquiries, buyer activity and completed deals before changing sales or development plans. |
| Investor Activity Score | Summarizes the supplied city-year investor-activity score. | Los Angeles has the highest five-year average score (about 5.13), while San Francisco's is about 3.64. Demand leadership and investor-activity leadership are not the same. | Avoid ranking markets on demand alone. Compare the score with prices, rents, construction and local portfolio availability. |
| Total New Construction | Sums the construction indicator once for each of the 30 City-Year pairs, not across all 120 income-bracket rows. | The indicator peaks at 5,461 in 2020 and is 2,245 in 2023. Los Angeles has the largest five-year city total (3,424). | Monitor supply pipeline changes with local demand and available-property counts. Confirm the meaning and units of the supplied construction indicator before treating it as literal completed units. |
| Average Size by Property Type | Compares typical property size across the visible property categories. | Average sizes are relatively close across Houses, Apartments, Condos and Townhouses in this dataset. | Do not assume property type alone explains price differences. Add neighbourhood, condition and other property attributes where available. |
| Demand Index vs. Home Price by City | Plots the city demand index against the average home-price indicator. The point position compares the two measures; confirm the bubble-size field in the PBIX before describing what bubble size represents. | San Francisco appears high on both demand and price; Los Angeles has a lower price indicator but the strongest investor-activity score in the supplied five-year comparison. | Use the visual to identify different market profiles for further investigation, not to claim expected returns or causal relationships. |
| New Construction & Investor Activity Trend | Compares annual city-level construction totals with investor-activity scores. | Construction falls after the 2020 peak, while investor activity does not follow an identical pattern. | Review supply and investor indicators together during market planning. Do not state that construction changes caused investor-score or price changes. |

**Management decision supported:** Decide which city profiles merit deeper due diligence—for example, high-demand/high-price markets versus lower-price markets with stronger investor-activity or construction indicators. Use the dashboard as a screening tool, not as a stand-alone investment recommendation.

**Important reading notes:** City-Year measures repeat across four income-bracket rows in the source. The DAX measure for Total New Construction uses City-Year summarization to avoid multiplying the figures by four. Confirm the bubble-size field and its meaning in the PBIX before publication.

### Page 3 — Buyer Segmentation & Affordability Stress

![Buyer Segmentation & Affordability Stress](dashboard_screenshots/Affordability.webp)

**Business problem this page addresses:**

Which income brackets show higher price-to-income ratios in the supplied affordability indicators, and how do those ratios change from 2019 to 2023?

| Visual / KPI | What it means | Business insight from the supplied data | Business recommendation and decision supported |
|---|---|---|---|
| Price-to-Income Ratio | Compares the supplied affordability ratio across four household income brackets. Higher ratios indicate lower affordability in the dataset's definition. | The $100K–$150K bracket has the highest average ratio (about 6.48x), followed by $75K–$100K (about 5.97x), $150K+ (about 5.87x) and $50K–$75K (about 5.54x). | Investigate the property price points and product mix that may serve these segments. Validate with actual buyer, financing and household-level evidence before targeting customers. |
| Affordability Ratio Trend by Income Bracket | Shows the supplied ratio over the five years for each income bracket. | The series is non-monotonic: different brackets move differently over time. It does not show one uniform affordability trend for all income groups. | Monitor changes by bracket rather than relying only on the overall average. Check the underlying data and definitions before explaining why a ratio changed. |
| Affordability Home Price | Displays the supplied affordability home-price field. | The metadata says the affordability fields are shared across cities for the same year and income bracket. They are not city-specific affordability observations. | Use this as an income-bracket indicator, not as evidence that a particular city has that exact affordability price. |
| Avg Income-Bracket Median | The updated KPI label should make clear that the measure averages the four supplied income-bracket median-income values. It is not the median income of all households. | The current screenshot still shows the earlier label “Median Household Income”; the latest PBIX revision reportedly updates this wording. | Keep the corrected label and refresh the screenshot. Do not describe the value as a population-wide median. |
| Affordability YoY Change | Averages the supplied affordability year-on-year change field in the current filter context. | This is an average of the supplied values, not a newly calculated affordability trend from property transactions. | Define the time and income-bracket filter context clearly before presenting the KPI as an overall movement. |
| Income Bracket & Year Affordability Matrix | Compares income-bracket fields, affordability price and ratio by year. | Demand and investor scores are city-year indicators repeated alongside the income-bracket rows; they are not income-specific measures. | Keep city-level market indicators separate from income-bracket affordability measures. Avoid implying that a demand score belongs to a particular income group. |

**Management decision supported:** Identify which income bands deserve further affordability research and consider whether the current property offering should be reviewed against those segments. The dashboard cannot establish actual buyer preferences or prove that an individual household cannot afford a property.

**Important reading notes:** The affordability fields are shared across cities for the same Year and Income_Bracket. A City slicer does not turn these shared values into city-specific household affordability evidence. The “moderate” and “severe” labels in the SQL output use project-defined thresholds, not a universal standard.

### Page 4 — Agent Performance & Data Quality Audit

![Agent Performance & Data Quality Audit](dashboard_screenshots/Agent_Performance_and_Audit.webp)

**Business problem this page addresses:**

What does the separate agent-level dataset show about reported sales and rental closures, experience and ratings—and are the source tables and cleaning actions sufficiently reconciled for management reporting?

| Visual / KPI | What it means | Business insight from the supplied data | Business recommendation and decision supported |
|---|---|---|---|
| Total Agents | Counts distinct Agent_ID values. | The source contains 5,000 unique agent records. | Use this as the size of the agent population covered by the file. |
| Total Sales Closed / Total Rentals Closed | Sums the cumulative closure counters stored on agent records. | The source records 1,245,717 sales and 746,625 rentals across the agent rows. These are sums of agent-level counters, not verified unique deals in a defined period. | Label them as reported agent closure counters. Do not use them as confirmed company-wide transaction totals or property sales. |
| Average Agent Rating | Averages the supplied ratings, which range from 3.00 to 5.00. | The average recorded rating is 4.00/5. | Use as a descriptive agent-population measure. The file does not contain review counts or customer-level feedback records to assess rating reliability. |
| Average Sales Closed & Agent Rating by Experience | Compares average reported closure counters and ratings across experience levels. | The visual allows a descriptive comparison, but the file does not establish that experience causes stronger sales or ratings. | Use it to identify questions for a deeper people-performance review, not to make causal claims or performance decisions without time periods and deal-level data. |
| Top 10 Agents: Sales vs. Rentals Closed | Compares the largest reported agent-level closure counters. | It identifies agents with higher recorded counters in this file. It does not connect those counters to individual properties or transactions. | Treat as a ranking of reported counters only. Add Agent_ID to a deal-level table before attributing revenue or outcomes to agents. |
| Data Quality Audit Matrix | Shows dataset row counts and the recorded SQL cleaning/integrity actions. | It visibly reports 20,000 property rows, while the main dashboard currently shows 19,246. This mismatch must be resolved. | Use the audit to track validation exceptions. Reconcile source counts, missing-value handling and transformations before distributing the report. |

**Management decision supported:** Use the agent file for high-level population benchmarking, identify where additional CRM data is needed, and decide whether the data is reliable enough for reporting. Do not attribute individual property sales or revenue to an agent using the current tables.

**Important dashboard fixes before publication:** The supplied Page 4 screenshot's bottom audit table appears to retain the title “Income Bracket & Year Affordability Matrix,” even though its columns show dataset row counts and SQL cleaning actions. Rename it to **Data Quality & Integrity Audit** (or similar). Also refresh the screenshot from the latest PBIX after the title and other recent KPI-label changes are confirmed.

### Data model

![Data Model](dashboard_screenshots/Data_Model.webp)

The model uses a City dimension to filter the property and market tables. Preserve the different table grains: one row per property, one row per agent, and one row per City-Year-Income_Bracket in the market table. Do not create a direct agent-to-property relationship without a real key. Market city-year measures must be aggregated once per City-Year; affordability fields must retain their income-bracket grain.

### Dashboard-wide business takeaway

The four pages work together as a decision-support sequence:

1. **Understand the market and portfolio:** compare city-level price and rent indicators with the property portfolio's location, type and status mix.
2. **Compare market opportunities:** view demand, investor activity, property characteristics and construction together rather than selecting a city from one KPI.
3. **Identify affordability questions:** see which supplied income brackets have higher price-to-income ratios and where more buyer-level evidence is needed.
4. **Check performance and trust:** review reported agent metrics while making data gaps and unsupported relationships visible before management acts.

The practical outcome is a more disciplined market-review process: use the dashboard to decide **where to investigate next, which metrics need validation, and what additional data is required**—not to claim guaranteed investment returns, completed sales growth or buyer behaviour that the source data cannot demonstrate.

## KPIs and definitions

| KPI | Definition and business meaning | Caution |
|---|---|---|
| Average Market Home Price | Average of `Avg_Home_Price` across 30 distinct City-Year observations | Not the average asking price of properties and not realized sale price |
| Average Market Monthly Rent | Average of `Avg_Rent_Price` across 30 City-Year observations | A market indicator, distinct from property-level `Rental_Price` |
| Sold Status Share | Properties marked Sold ÷ all property records | Not a lead-to-sale conversion rate |
| Total New Construction | Sum of `New_Construction_Count` across distinct City-Year pairs | Do not sum all 120 rows directly |
| Average Housing Demand Index | Mean of the distinct City-Year demand indicators | Index, not a count of buyers |
| Average Investor Activity Score | Mean of the distinct City-Year investor-activity scores | Score, not investment dollars or returns |
| Price-to-Income Ratio | Supplied affordability ratio averaged by income bracket | Supplied field; not recomputed from the two visible columns, and not city-specific |
| Agent Average Sales / Rentals | Average agent-level closure counters per agent | Not a period-based unique deal count |
| Average Price per Sq Ft | Should use the same properties with both non-missing asking price and size | The current DAX divides separate sums with different non-missing populations; revise before using |
| Gross Rental Yield | Annualized average property rent divided by average asking price in the current DAX | Indicative asking-based ratio only; not realized investor yield and excludes costs/vacancy |

## Business recommendations

1. **Build a balanced city market scorecard.** Review average price, demand, rent, investor activity and construction together. Avoid a single “best city” ranking.
2. **Improve pricing intelligence.** Compare asking prices by city, neighbourhood, type and size, and add actual completed sale prices before calling the analysis transaction-price optimization.
3. **Use affordability indicators carefully.** Investigate property price points and product mix for the higher-ratio income brackets, but validate with buyer-level and financing data before targeting segments.
4. **Monitor construction with demand.** Track changes in construction indicators alongside local demand and available property counts; do not assume that construction changes caused price changes.
5. **Improve transaction and agent data integration.** Add transaction/deal IDs, Property_ID, Agent_ID, buyer/customer ID, listing date, offer date, close date, realized sale price and rental contract information.
6. **Establish a repeatable data-quality process.** Reconcile the 20,000-versus-19,246 property count, document all exclusions and imputation decisions, and validate Power BI measures against the source data.

## Tools and technologies

- **MySQL:** data exploration, data quality checks, cleaning logic, aggregations, CTEs and window functions.
- **Power BI:** data modelling, interactive dashboard pages, KPI reporting and DAX measures.
- **DAX:** market, property, affordability and agent measures.
- **GitHub:** project versioning and portfolio presentation.

## Project workflow

1. Understand the datasets, their keys and their row-level grain.
2. Check missing values, duplicates, valid ranges and repeated city-year indicators.
3. Prepare cleaning and standardization logic.
4. Analyze city-level market trends, property portfolio patterns, construction and affordability.
5. Model the property and market tables around a shared City dimension.
6. Build Power BI pages and measures that preserve each dataset's grain.
7. Translate results into business insights, recommendations and limitations.

## Repository structure

```text
real-estate-market-transaction-analysis-sql-power-bi/
│
├── README.md
├── data/
│   ├── Final_Properties_Transactions.csv
│   ├── Final_Market_Trends.csv
│   └── Final_Agents_Clients.csv
│
├── sql/
│   └── Real_Estate_Market_Transaction_Analysis.sql
│
├── powerbi/
│   ├── Real_Estate_Market_Trend_Dashboard.pbix
│   └── DAX_Measures_and_KPIs.md
│
├── presentation/
│   └── Real_Estate_Market_Executive_Presentation.pptx
│
├── documentation/
│   ├── Data_Dictionary.docx
│   └── SQL_Stages_Questions_Query_Output.docx
│
└── dashboard_screenshots/
    ├── Real_Estate_Market_Pricing_Overview.webp
    ├── Supply_and_Demand.webp
    ├── Affordability.webp
    ├── Agent_Performance_and_Audit.webp
    └── Data_Model.webp
```

Only the three supplied datasets are listed. No separate cleaned dataset has been supplied, so the repository should not contain an invented `Cleaned/` folder or files. The SQL script should be corrected and split into stage files only if the final versions can be tested and documented.

## Limitations and future improvements

- The properties dataset has no transaction date. Year-wise property transaction analysis cannot be performed from it.
- `Listing_Price` is an asking-price field, not a confirmed sale price. `Status` is a current status label, not a dated transaction event.
- There are no buyer/client-level records, so buyer preferences and first-time-buyer behaviour cannot be directly measured.
- The agent dataset has no relationship key to properties or deals, so agent results cannot be attributed to property outcomes.
- Affordability fields are repeated across cities and are shared by Year and Income_Bracket; they should not be interpreted as city-specific affordability measures.
- The market dataset has only five annual points. Interest-rate comparisons are descriptive and cannot establish a causal effect or support a reliable forecast.
- The SQL/PBI property count and missing-value results must be reconciled with the 20,000-row raw CSV before publication.
- The current outlier update, missing-value imputation and duplicate-delete logic need correction and validation.
- The DAX price-per-square-foot and income-card labels need revision before their values are treated as final.

Future data additions should include dated listings and transactions, realized prices, deal IDs, buyer segments, agent-to-deal links, property condition, financing information and a documented data dictionary for every indicator.

## How to access the project

1. Review the data dictionary to understand each table's grain and fields.
2. Import the datasets into MySQL using the table names referenced by the SQL script, after applying the documented corrections.
3. Run the exploration and analysis queries against a reproducible database copy.
4. Open the PBIX file in Power BI Desktop and verify its relationships, DAX measures and page filters.
5. Use the executive presentation for the market findings, business implications and proposed management actions.

> Before publishing the CSV datasets publicly, confirm that their source permits redistribution. If permission is unclear, publish the analysis and screenshots without the raw data, or use a permitted sample dataset.

## Author

**Mohammed Muflih PM**  
Data Analyst Portfolio  
Tools: MySQL | Power BI | DAX
