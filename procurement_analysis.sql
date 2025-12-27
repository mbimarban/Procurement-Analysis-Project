USE procurement_analysis;

SELECT * 
FROM procurement_data 
LIMIT 10;

SELECT 
    Kraljic_Category,
    COUNT(*) AS Product_Count
FROM procurement_data
GROUP BY Kraljic_Category;


-- ================================================
-- ZADANIE 3: Analiza z procentami Single Source
-- ================================================

SELECT 
    Kraljic_Category,
    COUNT(*) AS Product_Count,
    AVG(Cost_per_Unit) AS Avg_Cost,
    AVG(Supply_Risk_Score) AS Avg_Supply_Risk,
    SUM(CASE WHEN Single_Source_Risk = 'Yes' THEN 1 ELSE 0 END) AS Single_Source_Count,
    ROUND(SUM(CASE WHEN Single_Source_Risk = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS Single_Source_Percent
FROM procurement_data
GROUP BY Kraljic_Category
ORDER BY Avg_Cost DESC;


-- Krok 1: Obliczamy wartość każdego produktu
SELECT 
    Product_ID,
    Product_Name,
    Order_Volume_Units,
    Cost_per_Unit,
    (Order_Volume_Units * Cost_per_Unit) AS Total_Value
FROM procurement_data
ORDER BY Total_Value DESC
LIMIT 10;


-- Krok 2: Dodajemy Kraljic Category
SELECT 
    Product_ID,
    Product_Name,
    Kraljic_Category,
    Order_Volume_Units,
    Cost_per_Unit,
    (Order_Volume_Units * Cost_per_Unit) AS Total_Value
FROM procurement_data
ORDER BY Total_Value DESC
LIMIT 10;

-- Krok 3: TOP 10 Strategic items według wartości
SELECT 
    Product_ID,
    Product_Name,
    Kraljic_Category,
    Order_Volume_Units,
    Cost_per_Unit,
    (Order_Volume_Units * Cost_per_Unit) AS Total_Value
FROM procurement_data
WHERE Kraljic_Category = 'Strategic'
ORDER BY Total_Value DESC
LIMIT 10;


-- Krok 4: Total value według kategorii Kraljic
SELECT 
    Kraljic_Category,
    COUNT(*) AS Product_Count,
    SUM(Order_Volume_Units * Cost_per_Unit) AS Total_Category_Value,
    AVG(Order_Volume_Units * Cost_per_Unit) AS Avg_Product_Value
FROM procurement_data
GROUP BY Kraljic_Category
ORDER BY Total_Category_Value DESC;

-- Krok 5a: ABC Classification dla wszystkich produktów
WITH ProductValues AS (
    SELECT 
        Product_ID,
        Product_Name,
        Kraljic_Category,
        (Order_Volume_Units * Cost_per_Unit) AS Total_Value
    FROM procurement_data
)
SELECT 
    Product_ID,
    Product_Name,
    Kraljic_Category,
    Total_Value
FROM ProductValues
ORDER BY Total_Value DESC
LIMIT 20;


-- Krok 5b: ABC Classification
WITH ProductValues AS (
    -- KROK 1: Obliczamy Total_Value dla każdego produktu
    SELECT 
        Product_ID,
        Product_Name,
        Kraljic_Category,
        (Order_Volume_Units * Cost_per_Unit) AS Total_Value
    FROM procurement_data
),
RankedProducts AS (
    -- KROK 2: Obliczamy Grand Total i Cumulative Value
    SELECT 
        *,
        SUM(Total_Value) OVER () AS Grand_Total,
        SUM(Total_Value) OVER (ORDER BY Total_Value DESC) AS Cumulative_Value
    FROM ProductValues
)



-- KROK 3: Obliczamy % i przypisujemy A/B/C
SELECT 
    Product_ID,
    Product_Name,
    Kraljic_Category,
    Total_Value,
    ROUND((Cumulative_Value / Grand_Total * 100), 2) AS Cumulative_Percent,
    CASE 
        WHEN (Cumulative_Value / Grand_Total) <= 0.80 THEN 'A'
        WHEN (Cumulative_Value / Grand_Total) <= 0.95 THEN 'B'
        ELSE 'C'
    END AS ABC_Category
FROM RankedProducts
ORDER BY Total_Value DESC
LIMIT 50;

-- Krok 5b: ABC Classification
WITH ProductValues AS (
    SELECT 
        Product_ID,
        Product_Name,
        Kraljic_Category,
        (Order_Volume_Units * Cost_per_Unit) AS Total_Value
    FROM procurement_data
),                                          -- ← PRZECINEK TUTAJ!
RankedProducts AS (
    SELECT 
        *,
        SUM(Total_Value) OVER () AS Grand_Total,
        SUM(Total_Value) OVER (ORDER BY Total_Value DESC) AS Cumulative_Value
    FROM ProductValues
)
SELECT 
    Product_ID,
    Product_Name,
    Kraljic_Category,
    Total_Value,
    ROUND((Cumulative_Value / Grand_Total * 100), 2) AS Cumulative_Percent,
    CASE 
        WHEN (Cumulative_Value / Grand_Total) <= 0.80 THEN 'A'
        WHEN (Cumulative_Value / Grand_Total) <= 0.95 THEN 'B'
        ELSE 'C'
    END AS ABC_Category
FROM RankedProducts
ORDER BY Total_Value DESC
LIMIT 50;


-- ================================================
-- FINAŁOWY QUERY: ABC × Kraljic Combined Analysis
-- ================================================

WITH ProductValues AS (
    -- KROK 1: Obliczamy Total_Value dla każdego produktu
    SELECT 
        Product_ID,
        Product_Name,
        Kraljic_Category,
        Supply_Risk_Score,
        Single_Source_Risk,
        (Order_Volume_Units * Cost_per_Unit) AS Total_Value
    FROM procurement_data
),
RankedProducts AS (
    -- KROK 2: Obliczamy Cumulative % i przypisujemy ABC
    SELECT 
        *,
        SUM(Total_Value) OVER () AS Grand_Total,
        SUM(Total_Value) OVER (ORDER BY Total_Value DESC) AS Cumulative_Value,
        CASE 
            WHEN (SUM(Total_Value) OVER (ORDER BY Total_Value DESC) / SUM(Total_Value) OVER ()) <= 0.80 THEN 'A'
            WHEN (SUM(Total_Value) OVER (ORDER BY Total_Value DESC) / SUM(Total_Value) OVER ()) <= 0.95 THEN 'B'
            ELSE 'C'
        END AS ABC_Category
    FROM ProductValues
)
-- KROK 3: Grupujemy według ABC + Kraljic i agregujemy
SELECT 
    CONCAT(ABC_Category, '-', Kraljic_Category) AS ABC_Kraljic_Combined,
    ABC_Category,
    Kraljic_Category,
    COUNT(*) AS Product_Count,
    ROUND(SUM(Total_Value), 2) AS Total_Category_Value,
    ROUND(AVG(Total_Value), 2) AS Avg_Product_Value,
    ROUND(AVG(Supply_Risk_Score), 2) AS Avg_Supply_Risk,
    SUM(CASE WHEN Single_Source_Risk = 'Yes' THEN 1 ELSE 0 END) AS Single_Source_Count,
    ROUND(SUM(CASE WHEN Single_Source_Risk = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS Single_Source_Percent
FROM RankedProducts
GROUP BY ABC_Category, Kraljic_Category
ORDER BY 
    FIELD(ABC_Category, 'A', 'B', 'C'),
    Total_Category_Value DESC;