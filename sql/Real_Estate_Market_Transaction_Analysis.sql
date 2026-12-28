create database real_estate_analysis ;

use real_estate_analysis ;

select * from final_properties_transactions ;

select * from final_market_trends ;

select * from final_agents_clients ;



# Data Exploration & Initial Assessment

 -- 1.How can we evaluate the completeness and reliability of the real estate dataset
-- to ensure sufficient data availability while identifying potential anomalies
--  or collection issues?


-- 1. Check total records across key tables 
select 'Properties Transactions' as `Table Name` , 
count(*) from  final_properties_transactions 

union all 

select 'Market Trends' as `Table Name` ,
count(*) from final_market_trends 

union all 

select 'Agent Clients' as 	`Table Name` , 
count(*) from final_agents_clients ;





-- 2 .How comprehensive is the transaction data, and does missing field
-- percentage impact market analysis depth?

select 'Listing Price' as column_name , count(*) - count(Listing_Price) as missing_values ,
concat(round( (count(*) - count(Listing_Price)) *100 / count(*),2),'%') as missing_Percentage
from final_properties_transactions 

union all 

select 'Property Type' as column_name , count(*) - count(Type) as missing_values ,
concat(round( (count(*) - count(Type)) * 100 / count(*),2),'%') as missing_percentage 
from final_properties_transactions 

union all 

select 'Size_SqFt' as column_name , count(*) - count(Size_SqFt) as missing_values , 
concat( round( (count(*) - count(Size_SqFt)) * 100 / count(*) ,2),'%') as missing_perecentage
from final_properties_transactions ;

-- > There is no missing Values are present in key columns. 
-- > So there is  no need of impute missing values . 



-- 3 . How can we detect duplicate property transactions, extreme pricing values,
-- and unrealistic sizes of property to ensure data accuracy?

-- identifying Duplicate records in key columns 

select count(*) as `Duplicate Records `
 from (
 select Property_ID,Listing_Price,Neighborhood ,
 count(*) as id_count 
 from final_properties_transactions
 where Property_ID is not null
 group by Property_ID,Listing_Price,Neighborhood 
 having count(*)>1 
 ) as duplicates ; 
 
 
 -- Checking for Extreme Pricing Values (Outliers in top 1% or negative/zero prices)
 
 select 
 Property_ID , City as Region , Neighborhood , 
 listing_price as Sales_Price 
 from final_properties_transactions 
 where Listing_Price < 0 or 
 Listing_Price >= (
 select 
 Listing_Price from final_properties_transactions
 order by Listing_Price desc 
 limit 1 offset 200 
) 
order by Sales_Price desc ;


-- Checking Unrealistic Property Size
select Property_ID ,City ,Neighborhood, 
Size_SqFt as `Size (Sqft)` , 
case
when  Size_SqFt <100 then 'Unusually Small'
else 'Unusually Large'
end as Issue
from final_properties_transactions
where Size_SqFt < 100 
or Size_SqFt >(
select Size_SqFt
from final_properties_transactions
order by Size_SqFt desc 
limit 1 offset 200)
order by `Size (Sqft)` desc ;



-- 2.Handle missing or undefined property types using a CASE statement & validate Property_IDs ?

select 
case 
when `Type` is null or type='' then 'Other' 
else Type
end as 'Standardized Property Type' , 
count(*) as Property_Type
from final_properties_transactions
where Property_ID is not null 
group by 
case 
when `Type` is null or type='' then 'Other' 
else Type
end ;



# Data Cleaning & Integrity Management .

set sql_safe_updates = 0 ;

-- impute missing prices using the median Listing_Price of 
-- similar properties within the same city and property type.

update final_properties_transactions as t 
join (
select City , Type , avg(Listing_Price) as avg_listing_price
from final_properties_transactions 
where Property_ID is not null 
group by City , Type) as sub 
on t.city=sub.city and t.Type=sub.Type
set t.Listing_Price=sub.avg_listing_price 
where t.Listing_Price is null ;

-- Impute missing property sizes using the mean size for the given property type and
-- city.


update final_properties_transactions as t 
join (select City , Type , avg(Size_SqFt) as avg_size
from final_properties_transactions
where Property_ID is not null 
group by City , Type ) as sub 
on t.city=sub.city and t.type=sub.type
set t.Size_SqFt=sub. avg_size 
where t.Size_SqFt is null ;


set sql_safe_updates = 1 ;

-- 2. How can we remove duplicate property transaction records based on
-- Property_ID, Listing_Price, and Neighborhood?



set sql_safe_updates = 0 ;


delete from final_Properties_Transactions
where Property_ID in (
    select Property_ID from (
        select Property_ID,
               row_number() over (
                   partition by  Property_ID, Listing_Price, Neighborhood 
                   order by  Property_ID
               ) as row_num
        from final_Properties_Transactions
    ) as  temp_duplicates
    where row_num > 1
);


set sql_safe_updates = 0 ;


-- 3. How can we correct extreme values in Listing_Price?


-- Remove negative or zero prices first .

delete from final_properties_transactions 
where Listing_Price < 0 ;


-- Cap values above the city's 99th percentile using a windowed CTE joined to the main table .

with city_percentiles as (
select Property_ID,
Listing_Price ,
percent_rank() over(partition by city order by Listing_Price) as pr_rank , 
avg(Listing_Price) over(partition by city)*2.5 as city_cap 
from final_properties_transactions
)
update final_properties_transactions as t 
join city_percentiles as ct 
on t.Property_ID=ct.Property_ID
set t.Listing_Price=ct.city_cap 
where ct.pr_rank>0.99 ;



# Market Trends & Pricing Analysis. 


-- 1. How does property pricing vary across different cities over time?

-- Calculate the average home price per year per city
select distinct(year) ,
city , 
Avg_Home_Price as Avg_Listing_Price 
from final_market_trends
order by year ,
city ;


-- Find the year-on-year percent change in average home prices from 2019 to 2023 ?

with yearly_avg as (
select year , 
avg(Avg_Home_Price) as Global_Avg_Price
from final_market_trends 
group by year 
 )
select concat(lag(year,1) over(order by year),'-',year) as Year_Range,
concat(round(
((Global_Avg_Price - lag(Global_Avg_Price ,1)  over(order by year)) 
/lag(Global_Avg_Price ,1)  over(order by year)) * 100,
2
),'%') as Percent_Changes 
from  yearly_avg
;


-- 2. Which cities have the highest and lowest property values, and which have
-- seen the fastest price growth?

-- Year-over-Year price fluctuations and current prices per city


with City_Yearly_Trends as (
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

-- see which locations have the highest and lowest property values.

(select 'Highest Property Value' as Property_Value ,
 year ,
city from  final_market_trends 
order by Avg_Home_Price desc 
limit 1) 

union all 

(select 'Lowest Property Value ' as Property_Value , 
year , 
city from final_market_trends
order by Avg_Home_Price 
limit 1 );



-- 3.How do property prices vary by property type?

-- Compare average listing prices for each property type to identify the most
-- expensive and affordable housing options.

select 
case 
when type='' or type is null then 'Others'
else Type 
end as Type
,round( avg(Listing_Price),2) as Average_Listing_Price 
from final_properties_transactions 
group by 
case 
when type='' or type is null then 'Others'
else Type 
end
order by Average_Listing_Price  desc 
 ;



-- 4. Which property types are most frequently listed, and how does listing
-- volume vary across cities?

-- identifying property that frequently listed 
select 
case 
when type ='' or type is null then 'others'
else type 
end as Type 
, city , 
count(Property_ID) as Listings_Count 
from final_properties_transactions 
group by 
case 
when type ='' or type is null then 'others'
else type 
end ,city  
order by Listings_Count  desc ;




-- 5.How do interest rate changes impact property prices? 


-- Compare average home prices  at different interest rate levels
-- to understand pricing sensitivity.


with Intrst_Rate_Summary  as (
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
 
 
 #Buyer Behavior & Investment Patterns :
 
 select * from final_market_trends ;
 
-- 1. Which Cities Exhibit the Strongest Housing Demand, and What Are the
-- Typical Home and Rent Prices in These Areas?

select City , 
round(max(Housing_Demand_Index),2) as Highest_Housing_Demand_Index , 
round(avg(Avg_Home_Price),2) as Average_Typical_Home_Price , 
round(avg(Avg_Rent_Price),2) as Average_Typical_Rental_Price 
from final_market_trends 
group by City 
order by  Highest_Housing_Demand_Index desc  ;



-- 2.What is the distribution of property sizes across different property types?

select 
case 
when Type='' or Type is null then 'Others'
else Type 
end as Property_Type 
, avg(Size_SqFt) as Avg_Size_SQft
from final_properties_transactions 
group by 
case 
when Type='' or Type is null then 'Others'
else Type 
end
order by Avg_Size_SQft desc ;



#Housing Supply & Market Competitiveness : 



-- 1.Which years saw the highest number of new property developments?


-- Track total new properties built each year across all cities 

select year , 
sum(New_Construction_Count) as `New Properties Biult`
from final_market_trends 
group by year 
order by year ;


-- Identify the year with the highest and lowest newly constructed properties

(select 'Highest New Property' as Category , 
year from final_market_trends 
group by year
order by sum(New_Construction_Count) desc 
limit 1 )

union all 

(select 'Lowest New Property' as Category , 
year from final_market_trends
group by Year
order by sum(New_Construction_Count) asc 
limit 1) ;




-- 2.Which cities have experienced the most new construction over the past
-- years?


select City ,
sum(New_Construction_Count) as `New Property Bulit`
from final_market_trends 
group by City 
order by `New Property Bulit` ;




-- 3.How does new construction impact average home prices?

select Year , 
sum(New_Construction_Count) as `New Property Bulit`,
round(avg(Avg_Home_Price),2) as `Average Home Price`
from final_market_trends 
group by Year 
order by Year ;



-- 4.Which cities have seen the highest changes in investor activity? 

select 
city , 
round(max(Investor_Activity_Score) - min(Investor_Activity_Score),2) as `Investor Activity change`
from final_market_trends 
group by City
order by `Investor Activity change` desc ;



# Buyer Segmentation & Affordability Challenges : 



-- 1.Which buyer segments are most active in the real estate market, and how do
-- their preferences change over time?


with combined_segments as (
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



-- 2.Which income brackets experience the most significant affordability
-- challenges?

with income_affordability as (
select Income_Bracket ,
avg(Affordability_Price_to_Income_Ratio) as Price_To_Income_Ratio 
from final_market_trends 
group by Income_Bracket
)
select Income_Bracket , 
Price_To_Income_Ratio, 
case 
when Price_To_Income_Ratio > 6 then 'Severely Unaffordable'
when Price_To_Income_Ratio between 5 and 6 then 'Moderately Unaffordable'
else 'Affordable'
end as Affordability_Stress
from  income_affordability ;



-- 3. Which cities attract the highest investor activity?

with investor_activity as ( 
select city , 
avg(Investor_Activity_Score) as Average_Investor_Activity
from final_market_trends 
group by city
 )

select city , 
round(Average_Investor_Activity) as Average_Investor_Activity ,
dense_rank() over(order by Average_Investor_Activity desc ) as Investor_Rank 
from investor_activity ;








