/* =====================================================================
   BTL2 - Phan mo rong: gia va ton kho cua san pham (bang Product_Variant)
   Nguoi thuc hien: Kiet (backend)

   Muc dich: khi tao san pham tu giao dien, nguoi ban nhap gia va ton kho.
   Backend tao mot bien the mac dinh "Mặc định" trong Product_Variant.
   Day la phan mo rong ngoai muc 2.1 (2.1 van chi thao tac tren bang Product).

   Ma loi 52111..52118 (khong trung voi 52101..52110 cua usp_Product_*).
   Chay sau V2-shopee_schema.sql, H2_seed.sql va BTL2_2.1_usp_Product_CRUD.sql.
   ===================================================================== */
USE ShopeeDB;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   0a. Kiem tra gia va ton kho (dung chung cho Insert va Update)
     52114  Gia ban de trong
     52115  Gia ban ngoai khoang 1 den 1.000.000.000
     52116  Ton kho de trong hoac am
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Variant_ValidatePriceStock
    @Current_Price  DECIMAL(15,0),
    @Stock_Quantity INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @Current_Price IS NULL
        THROW 52114, N'Giá bán không được để trống.', 1;

    IF @Current_Price < 1 OR @Current_Price > 1000000000
        THROW 52115, N'Giá bán phải từ 1 đến 1.000.000.000 ₫.', 1;

    IF @Stock_Quantity IS NULL OR @Stock_Quantity < 0
        THROW 52116, N'Tồn kho phải là số nguyên không âm.', 1;
END;
GO

/* ---------------------------------------------------------------------
   0b. Kiem tra ten phan loai: khong rong, toi da 100 ky tu,
       khong trung ten trong cung san pham.
     52112  Ten rong
     52113  Ten qua 100 ky tu
     52118  Ten trung voi phan loai khac cua cung san pham
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Variant_ValidateName
    @Variant_Name NVARCHAR(MAX),
    @Product_ID   INT,
    @Exclude_Variant_ID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @msg NVARCHAR(2048);

    IF @Variant_Name IS NULL OR LEN(@Variant_Name) = 0
        THROW 52112, N'Tên phân loại không được để trống.', 1;

    IF LEN(@Variant_Name) > 100
    BEGIN
        SET @msg = N'Tên phân loại dài ' + CAST(LEN(@Variant_Name) AS NVARCHAR(20))
                 + N' ký tự; tối đa 100 ký tự.';
        THROW 52113, @msg, 1;
    END;

    IF EXISTS (SELECT 1 FROM dbo.Product_Variant
               WHERE Product_ID = @Product_ID
                 AND Variant_Name = @Variant_Name
                 AND Variant_ID <> ISNULL(@Exclude_Variant_ID, -1))
    BEGIN
        SET @msg = N'Sản phẩm đã có phân loại tên "' + @Variant_Name + N'".';
        THROW 52118, @msg, 1;
    END;
END;
GO

/* ---------------------------------------------------------------------
   1. THEM bien the (INSERT) - dung khi tao san pham moi
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Variant_Insert
    @Product_ID     INT,
    @Variant_Name   NVARCHAR(MAX) = N'Mặc định',
    @Current_Price  DECIMAL(15,0),
    @Stock_Quantity INT,
    @New_Variant_ID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @msg NVARCHAR(2048);

    BEGIN TRY
        SET @Variant_Name = LTRIM(RTRIM(@Variant_Name));

        IF @Product_ID IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Product WHERE Product_ID = @Product_ID)
        BEGIN
            SET @msg = N'Không tìm thấy sản phẩm ID ' + ISNULL(CAST(@Product_ID AS NVARCHAR(20)), N'NULL') + N'.';
            THROW 52111, @msg, 1;
        END;

        EXEC dbo.usp_Variant_ValidateName @Variant_Name, @Product_ID, NULL;
        EXEC dbo.usp_Variant_ValidatePriceStock @Current_Price, @Stock_Quantity;

        BEGIN TRANSACTION;
            INSERT INTO dbo.Product_Variant (Product_ID, Variant_Name, Current_Price, Stock_Quantity)
            VALUES (@Product_ID, @Variant_Name, @Current_Price, @Stock_Quantity);

            SET @New_Variant_ID = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   2. SUA gia va ton kho cua bien the (UPDATE)
   Ten phan loai khong doi trong thao tac nay.
   Ma loi: 52117 khong tim thay bien the.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Variant_Update
    @Variant_ID     INT,
    @Current_Price  DECIMAL(15,0),
    @Stock_Quantity INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @msg NVARCHAR(2048);

    BEGIN TRY
        IF @Variant_ID IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Product_Variant WHERE Variant_ID = @Variant_ID)
        BEGIN
            SET @msg = N'Không tìm thấy phân loại ID ' + ISNULL(CAST(@Variant_ID AS NVARCHAR(20)), N'NULL') + N'.';
            THROW 52117, @msg, 1;
        END;

        EXEC dbo.usp_Variant_ValidatePriceStock @Current_Price, @Stock_Quantity;

        BEGIN TRANSACTION;
            UPDATE dbo.Product_Variant
            SET Current_Price  = @Current_Price,
                Stock_Quantity = @Stock_Quantity
            WHERE Variant_ID = @Variant_ID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
