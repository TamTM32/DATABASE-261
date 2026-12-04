USE ShopeeDB;
GO

/* PROCEDURE sp_SearchProducts, search products
	- whose prices are within @MinPrice and @MaxPrice
	- whose ratings are higher than @MinRating
	- both of the above
INPUT:
	- @Keyword		: product's name
	- @Category_Name: category's name
	- @MinPrice
	- @MaxPrice
	- @MinRating	
	- @SortCrit		: sorting criteria ('TopRated', 'PriceAsc', 'PriceDesc', 'BestSelling', 'Newest')
	- @PageNumber	: current page
	- @PageCap		: page's capacity (for pagination)
	- @MinOrders	: minimum number of delivered orders containing the product

*/

CREATE OR ALTER PROCEDURE dbo.sp_SearchProducts
	@Keyword		NVARCHAR(100)	= NULL,
	@Category_Name	NVARCHAR(100)	= NULL,
	@MinPrice		DECIMAL(15, 0)	= NULL,
	@MaxPrice		DECIMAL(15, 0)	= NULL,
	@MinRating		DECIMAL(3, 2)	= NULL,
	@SortCrit		VARCHAR(15)		= 'TopRated',
	@PageNumber		INT				= 1,
	@PageCap		INT				= 20,
	@MinOrders	INT				= NULL -- so don da giao toi thieu cua san pham (HAVING)
AS
BEGIN
	SET NOCOUNT ON;

	/* Check input's validity 
		- @MinPrice <= @MaxPrice
		- 1.00 <= @MinRating <= 5.00
		- @SortCrit is either 'TopRated', 'PriceAsc', 'PriceDesc', 'BestSelling' or 'Newest')
		- @PageNumber >= 1
		- @PageNumber >= 1 
		- @PageCap = 20 if @PageCap < 1 
	*/
	IF @MinPrice IS NOT NULL AND @MaxPrice IS NOT NULL AND @MinPrice > @MaxPrice
	BEGIN;
		THROW 52020, N'MinPrice must not greater than MaxPrice.', 1;
	END;

	IF @MinRating IS NOT NULL AND (@MinRating < 1.00 OR @MinRating > 5.00)
	BEGIN;
		THROW 52021, N'MinRating must be between 1.00 and 5.00.', 1;
	END;

	IF @SortCrit NOT IN ('TopRated', 'PriceAsc', 'PriceDesc', 'BestSelling', 'Newest')
	BEGIN;
		THROW 52022, N'Invalid SortCrit. Allowed: TopRated, PriceAsc, PriceDesc, BestSelling, Newest.', 1;
	END;

	IF @PageNumber < 1 SET @PageNumber = 1;
	IF @PageCap < 1 SET @PageCap = 20;

	/* QUERIES */
	WITH TargetCategories AS (
		-- Find all categories that match @Category_Name
		SELECT Category_ID
		FROM dbo.Category 
		WHERE Category_Name LIKE N'%' + @Category_Name + N'%' AND @Category_Name IS NOT NULL
		
		UNION ALL

		-- Recursive: Take all children categories
		SELECT c.Category_ID
		FROM dbo.Category c
		JOIN TargetCategories tc ON c.Parent_Category_ID = tc.Category_ID
    ),
    VariantSales AS (
        -- Get sold quantity by Variant_ID
        SELECT 
            od.Variant_ID,
            SUM(od.Purchased_Quantity) AS Sold_Qty
        FROM dbo.Order_Detail od
        JOIN dbo.Orders o ON od.Order_ID = o.Order_ID
        WHERE o.Status = 'Delivery Successful'
        GROUP BY od.Variant_ID
    ),
    ProductOrders AS (
        -- So don hang da giao va doanh thu (so luong x gia tai thoi diem dat) theo san pham
        SELECT pv.Product_ID,
            COUNT(DISTINCT od.Order_ID) AS Order_Count,
            SUM(od.Purchased_Quantity * od.Unit_Price_At_Order_Time) AS Revenue
        FROM dbo.Order_Detail od
        JOIN dbo.Orders o ON od.Order_ID = o.Order_ID
        JOIN dbo.Product_Variant pv ON od.Variant_ID = pv.Variant_ID
        WHERE o.Status = 'Delivery Successful'
        GROUP BY pv.Product_ID
    ),
    ProductStats AS (
        --
        SELECT 
            p.Product_ID,
            p.Name AS Product_Name,
            p.Average_Rating,
            c.Category_ID,
            c.Category_Name,
            s.User_ID AS Seller_ID,
            s.Shop_Name,
            -- Min_Price, Max_Price of a variant
            MIN(pv.Current_Price) AS Min_Price,
            MAX(pv.Current_Price) AS Max_Price,
            SUM(pv.Stock_Quantity) AS Total_Stock,
            -- If Total_Sold is NULL, set it to 0
            ISNULL(SUM(vs.Sold_Qty), 0) AS Total_Sold,
            -- So don da giao va doanh thu tu CTE ProductOrders
            MAX(ISNULL(po.Order_Count, 0)) AS Order_Count,
            MAX(ISNULL(po.Revenue, 0)) AS Revenue,
            (
                -- SELECT 1 image for each product  
                SELECT TOP 1 pi.Image_URL 
                FROM dbo.Product_Image pi 
                WHERE pi.Product_ID = p.Product_ID
                ORDER BY pi.Image_URL ASC
            ) AS Thumbnail_URL
        FROM dbo.Product p
        -- JOIN Category to have Category_Name
        JOIN dbo.Category c ON p.Category_ID = c.Category_ID
        -- JOIN Seller to have Shop_Name
        JOIN dbo.Seller s ON p.Seller_ID = s.User_ID
        -- JOIN Product_Variant to have Current_Price and Stock_Quantity of each variant
        JOIN dbo.Product_Variant pv ON p.Product_ID = pv.Product_ID
        LEFT JOIN VariantSales vs ON pv.Variant_ID = vs.Variant_ID
        LEFT JOIN ProductOrders po ON po.Product_ID = p.Product_ID
        /* FILTER:
            - Filter by @Keyword. If @Keyword is NULL, skip
            - Filter by @Category_Name, If @Category_Name is NULL, skip
            - Filter by @MinRating. If @Min_Rating is NULL, skip
        */
        WHERE (@Keyword IS NULL OR p.Name LIKE N'%' + @Keyword + N'%')
          AND (@Category_Name IS NULL OR p.Category_ID IN (SELECT DISTINCT Category_ID FROM TargetCategories))
          AND (@MinRating IS NULL OR p.Average_Rating >= @MinRating)
        GROUP BY
            p.Product_ID, p.Name, p.Average_Rating, 
            c.Category_ID, c.Category_Name, s.User_ID, s.Shop_Name
        /* HAVING: loc theo khoang gia tren cac gia tri tong hop cua tung san pham.
           Max_Price >= @MinPrice: san pham co phan loai dat muc gia toi thieu
           Min_Price <= @MaxPrice: san pham co phan loai nam trong muc gia toi da */
        HAVING (@MinPrice IS NULL OR MAX(pv.Current_Price) >= @MinPrice)
           AND (@MaxPrice IS NULL OR MIN(pv.Current_Price) <= @MaxPrice)
           AND (@MinOrders IS NULL OR MAX(ISNULL(po.Order_Count, 0)) >= @MinOrders)
    )
    SELECT 
        Product_ID,
        Product_Name,
        Category_ID,
        Category_Name,
        Seller_ID,
        Shop_Name,
        Min_Price,
        Max_Price,
        Total_Stock,
        Total_Sold,
        Average_Rating,
        Order_Count,
        Revenue,
        Thumbnail_URL,
        COUNT(*) OVER() AS Total_Records
    FROM ProductStats
    ORDER BY
        CASE WHEN @SortCrit = 'PriceAsc'    THEN Min_Price END ASC,
        CASE WHEN @SortCrit = 'PriceDesc'   THEN Min_Price END DESC,
        CASE WHEN @SortCrit = 'TopRated'    THEN Average_Rating END DESC,
        CASE WHEN @SortCrit = 'BestSelling' THEN Total_Sold END DESC,
        Product_ID DESC
    OFFSET (@PageNumber - 1) * @PageCap ROWS
    FETCH NEXT @PageCap ROWS ONLY;
END;
GO
