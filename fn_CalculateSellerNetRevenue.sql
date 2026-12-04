USE ShopeeDB;
GO

CREATE OR ALTER FUNCTION dbo.fn_CalculateSellerNetRevenue
(
    @Seller_ID INT,
    @FromDate  DATETIME2(0),
    @ToDate    DATETIME2(0)
)
RETURNS DECIMAL(15,0)
AS
BEGIN
    /* Check input's validity */
    -- Check if @Seller_ID exists
    IF @Seller_ID IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Seller WHERE User_ID = @Seller_ID)
        RETURN -1;

    -- Set up @FromDate and @ToDate
    IF @ToDate IS NULL 
        SET @ToDate = SYSDATETIME();
    IF @FromDate IS NULL
        SET @FromDate = DATEADD(DAY, -7, @ToDate);

    -- Ensure @FromDate <= @ToDate
    IF @FromDate > @ToDate
        RETURN -1;

    -- Variables declaration
    DECLARE @NetRevenue    DECIMAL(15,0) = 0;
    DECLARE @OrderID       INT;
    DECLARE @OrderSubtotal DECIMAL(15,0);
    DECLARE @RefundAmount  DECIMAL(15,0);

    -- A cursor to retrieve successfully delivered order of @Seller_ID
    DECLARE cur_SellerOrders CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT o.Order_ID
        FROM dbo.Orders o
        JOIN dbo.Order_Detail od ON o.Order_ID = od.Order_ID
        JOIN dbo.Product_Variant pv ON od.Variant_ID = pv.Variant_ID
        JOIN dbo.Product p ON pv.Product_ID = p.Product_ID
        WHERE p.Seller_ID = @Seller_ID
          AND o.Status = 'Delivery Successful'
          AND o.Delivered_At BETWEEN @FromDate AND @ToDate;

    OPEN cur_SellerOrders;
    FETCH NEXT FROM cur_SellerOrders INTO @OrderID;

    -- WHILE-loop iterates all orders
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Lấy tổng tiền hàng của riêng Seller này trong đơn hàng @OrderID
        SELECT @OrderSubtotal = ISNULL(SUM(od.Purchased_Quantity * od.Unit_Price_At_Order_Time), 0)
        FROM dbo.Order_Detail od
        JOIN dbo.Product_Variant pv ON od.Variant_ID = pv.Variant_ID
        JOIN dbo.Product p ON pv.Product_ID = p.Product_ID
        WHERE od.Order_ID = @OrderID
          AND p.Seller_ID = @Seller_ID;

        -- Kiểm tra xem đơn hàng này có yêu cầu hoàn tiền thành công ('Refunded') không
        SELECT @RefundAmount = ISNULL(SUM(Refund_Amount), 0)
        FROM dbo.Return_Request
        WHERE Order_ID = @OrderID
          AND Return_Status = 'Refunded';

        -- Cộng dồn doanh thu thuần (nếu hoàn tiền lớn hơn tiền hàng thì chỉ trừ tối đa bằng tiền hàng)
        IF @RefundAmount >= @OrderSubtotal
            SET @NetRevenue = @NetRevenue + 0;
        ELSE
            SET @NetRevenue = @NetRevenue + (@OrderSubtotal - @RefundAmount);

        FETCH NEXT FROM cur_SellerOrders INTO @OrderID;
    END;

    CLOSE cur_SellerOrders;
    DEALLOCATE cur_SellerOrders;

    RETURN @NetRevenue;
END;
GO