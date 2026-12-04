/* Kich ban demo cho phan mo rong gia/ton kho. Chay sau BTL2_Mo_rong_Variant_CRUD.sql */
USE ShopeeDB;
GO
SET NOCOUNT ON;
DECLARE @P INT, @V INT;

PRINT N'--- 1. Tao san pham + bien the mac dinh (hop le) ---';
BEGIN TRY
    EXEC dbo.usp_Product_Insert @Name = N'Demo gia ton kho', @Category_ID = 2, @Seller_ID = 1, @New_Product_ID = @P OUTPUT;
    EXEC dbo.usp_Variant_Insert @Product_ID = @P, @Current_Price = 150000, @Stock_Quantity = 20, @New_Variant_ID = @V OUTPUT;
    PRINT N'OK: san pham ' + CAST(@P AS NVARCHAR(20)) + N', bien the ' + CAST(@V AS NVARCHAR(20));
    SELECT Variant_ID, Variant_Name, Current_Price, Stock_Quantity FROM dbo.Product_Variant WHERE Product_ID = @P;
END TRY
BEGIN CATCH PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE(); END CATCH;

PRINT N'--- 2. Gia = 0 (ky vong 52115) ---';
BEGIN TRY EXEC dbo.usp_Variant_Update @Variant_ID = @V, @Current_Price = 0, @Stock_Quantity = 5;
END TRY BEGIN CATCH PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE(); END CATCH;

PRINT N'--- 3. Ton kho am (ky vong 52116) ---';
BEGIN TRY EXEC dbo.usp_Variant_Update @Variant_ID = @V, @Current_Price = 150000, @Stock_Quantity = -1;
END TRY BEGIN CATCH PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE(); END CATCH;

PRINT N'--- 4. Sua hop le ---';
BEGIN TRY EXEC dbo.usp_Variant_Update @Variant_ID = @V, @Current_Price = 135000, @Stock_Quantity = 15;
    SELECT Variant_ID, Current_Price, Stock_Quantity FROM dbo.Product_Variant WHERE Variant_ID = @V;
END TRY BEGIN CATCH PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE(); END CATCH;

PRINT N'--- 5. Them bien the trung ten (ky vong 52118) ---';
BEGIN TRY EXEC dbo.usp_Variant_Insert @Product_ID = @P, @Variant_Name = N'mặc định', @Current_Price = 1000, @Stock_Quantity = 1;
END TRY BEGIN CATCH PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE(); END CATCH;

PRINT N'--- 6. Sua bien the khong ton tai (ky vong 52117) ---';
BEGIN TRY EXEC dbo.usp_Variant_Update @Variant_ID = 99999, @Current_Price = 1000, @Stock_Quantity = 1;
END TRY BEGIN CATCH PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE(); END CATCH;

PRINT N'--- 7. Don dep: xoa san pham demo ---';
EXEC dbo.usp_Product_Delete @Product_ID = @P;
GO
