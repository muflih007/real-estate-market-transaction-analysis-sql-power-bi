# DAX Measures and KPI Definitions

This document records the measures supplied for the Real Estate Market & Transaction Analysis dashboard and the definition changes recommended during review. The PBIX file has not been edited by this document.

## Agent performance

| Supplied measure | Supplied calculation | Meaning / caveat |
|---|---|---|
| Avg Agent Experience (Yrs) | `AVERAGE(final_agents_clients[Experience_Years])` | Mean reported agent experience. |
| Avg Agent Rating | `AVERAGE(final_agents_clients[Agent_Rating])` | Mean agent rating on the supplied 3–5 scale. |
| Avg Rentals per Agent | `AVERAGE(final_agents_clients[Total_Rentals_Closed])` | Mean reported rental-closure counter per agent. |
| Avg Sales per Agent | `AVERAGE(final_agents_clients[Total_Sales_Closed])` | Mean reported sales-closure counter per agent. |
| Total Agents | `DISTINCTCOUNT(final_agents_clients[Agent_ID])` | Number of distinct agent records. |
| Total Sales Closed | `SUM(final_agents_clients[Total_Sales_Closed])` | Sum of agent-level reported sales counters; not verified unique deals in a stated period. |
| Total Rentals Closed | `SUM(final_agents_clients[Total_Rentals_Closed])` | Sum of agent-level reported rental counters; not verified unique deals in a stated period. |
| Total Deals Closed | `[Total Sales Closed] + [Total Rentals Closed]` | Rename to **Reported Sales + Rental Closures** unless the source confirms these are unique period-based deals. |

The agent table has no Property_ID, deal ID or transaction date. Do not attribute these counters to individual properties or use them as property sales conversion.

## Market trends and demand

| Supplied measure | Supplied calculation | Meaning / caveat |
|---|---|---|
| Avg Market Home Price | `AVERAGE(final_market_trends[Avg_Home_Price])` | Mean of repeated City-Year values; because every City-Year is repeated four times evenly, the overall average matches the 30 City-Year average. For clarity, calculate from a City-Year summary table. |
| Avg Monthly Rent | `AVERAGE(final_market_trends[Avg_Rent_Price])` | Mean city-year market rent indicator, not the property-level Rental_Price average. |
| Avg New Construction | `AVERAGE(final_market_trends[New_Construction_Count])` | Average City-Year construction indicator under the balanced source grain. |
| Housing Demand Index | `AVERAGE(final_market_trends[Housing_Demand_Index])` | Average city-year demand index; an index, not a buyer count. |
| Investor Activity Score | `AVERAGE(final_market_trends[Investor_Activity_Score])` | Average city-year score; not investment amount or return. |
| Mortgage Interest Rate | `AVERAGE(final_market_trends[Interest_Rate])` | Mean annual rate in the five-year source series. |
| Unemployment Rate | `AVERAGE(final_market_trends[Unemployment_Rate])` | Mean of the supplied city-year unemployment indicators. |
| Rent to Price Ratio % | `DIVIDE([Avg Monthly Rent] * 12, [Avg Market Home Price], 0)` | Indicative market rent-to-price ratio. It is not a net rental yield or guaranteed investment return. |
| Total New Construction | `SUMX(SUMMARIZE(final_market_trends, [City], [Year]), CALCULATE(AVERAGE([New_Construction_Count])))` | Correctly aggregates one construction value per City-Year, avoiding the four repeated income-bracket rows. |

**Modeling rule:** The market table has 120 records but only 30 distinct City-Year pairs. City-year fields are repeated over four income brackets. Do not directly sum `Avg_Home_Price`, `New_Construction_Count`, `Housing_Demand_Index`, `Interest_Rate` or `Investor_Activity_Score` over all 120 rows. Use a City-Year summary for market-level aggregations.

## Affordability

| Supplied measure | Supplied calculation | Recommended label / caveat |
|---|---|---|
| Affordability Home Price | `AVERAGE(final_market_trends[Affordability_Avg_Home_Price])` | Average of supplied affordability home-price values across year and income-bracket records. These values are shared across cities. |
| Affordability YoY Change | `AVERAGE(final_market_trends[Affordability_Change_YoY])` | Average of source YoY change values in the current filter context; not necessarily the latest year's change. Show year and income-bracket context. |
| Median Household Income | `AVERAGE(final_market_trends[Affordability_Median_Household_Income])` | Rename to **Average of Income-Bracket Median Values**. The supplied measure averages the four bracket medians; it is not a median of all households. |
| Price to Income Ratio | `AVERAGE(final_market_trends[Affordability_Price_to_Income_Ratio])` | Average of supplied ratio values. The field is repeated across cities for each Year and Income_Bracket; do not present it as city-specific. |

The dashboard's “Moderate” and “Severe” affordability labels use project-defined cut-offs. Document the thresholds wherever those labels appear.

## Properties and portfolio

| Supplied measure | Supplied calculation | Meaning / caveat |
|---|---|---|
| Total Properties | `COUNTROWS(properties_transactions)` | Should reconcile to 20,000 rows in the uploaded raw CSV. The current PBIX displays 19,246 and must be reconciled. |
| Available Properties | `CALCULATE([Total Properties], properties_transactions[Status] = "Available")` | Count of records currently labelled Available. |
| Rented Properties | `CALCULATE([Total Properties], properties_transactions[Status] = "Rented")` | Count of records labelled Rented. |
| Sold Properties | `CALCULATE([Total Properties], properties_transactions[Status] = "Sold")` | Count of records labelled Sold; not a dated completed transaction count. |
| Sold Rate % | `DIVIDE([Sold Properties], [Total Properties], 0)` | Rename to **Sold Status Share %**. It is a portfolio status share, not a sales conversion rate. |
| Avg Listing Price | `AVERAGE(properties_transactions[Listing_Price])` | Average non-missing asking price, not realized sale price. |
| Total Listing Value | `SUM(properties_transactions[Listing_Price])` | Sum of non-missing asking prices, not company revenue or completed transaction value. |
| Avg Property Rental | `AVERAGE(properties_transactions[Rental_Price])` | Average monthly asking rental value in the property file. |
| Avg Size (SqFt) | `AVERAGE(properties_transactions[Size_SqFt])` | Average non-missing property size. |
| Avg Price Per SqFt | `DIVIDE(SUM(Listing_Price), SUM(Size_SqFt), 0)` | The current version divides sums from different non-missing populations. Use the same complete-case rows for numerator and denominator. |
| Gross Rental Yield % | `DIVIDE([Avg Property Rental] * 12, [Avg Listing Price], 0)` | Ratio of average annual asking rent to average asking price. It is not a net or realized yield and does not account for vacancy, costs or financing. |

### Recommended complete-case price per square foot

```DAX
Avg Price Per SqFt (Complete Cases) =
VAR ValidProperties =
    FILTER (
        properties_transactions,
        NOT ISBLANK ( properties_transactions[Listing_Price] )
            && NOT ISBLANK ( properties_transactions[Size_SqFt] )
            && properties_transactions[Size_SqFt] > 0
    )
RETURN
    DIVIDE (
        SUMX ( ValidProperties, properties_transactions[Listing_Price] ),
        SUMX ( ValidProperties, properties_transactions[Size_SqFt] ),
        0
    )
```

This produces a weighted portfolio-level asking-price-per-square-foot ratio using only properties with both values present. It should still be labelled as an asking-price metric.

## Before publishing the PBIX

1. Reconcile the 19,246 PBIX count with the 20,000-row source.
2. Confirm how missing Type, Listing_Price and Size_SqFt values were handled.
3. Rename Sold Rate % to Sold Status Share %.
4. Rename Median Household Income to Average of Income-Bracket Median Values.
5. Correct Avg Price Per SqFt to use the same complete-case property population.
6. Keep Total New Construction at City-Year grain.
7. Treat agent closure measures as agent-level reported counters only.
8. Clearly distinguish market home-price indicators from property asking prices and realized sale prices.
