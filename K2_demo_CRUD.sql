/* =====================================================================
   BTL2 - Muc 2.1: kich ban demo cho usp_Product_Insert / Update / Delete
   Chay sau BTL2_2.1_usp_Product_CRUD.sql, tren du lieu mau H2_seed.sql.
   Moi ca nam trong TRY/CATCH va in ket qua ra tab Messages.
   Du lieu mau (H2): San pham 1, 2, 7 co don + danh gia; san pham 3 co don
   nhung khong danh gia; san pham 11 chua tung duoc dat va chua danh gia.
   ===================================================================== */
USE ShopeeDB;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @NewID INT;

PRINT N'--- 1. THEM hop le (danh muc 2 Dien thoai, shop 1 An Tech Store) ---';
BEGIN TRY
    EXEC dbo.usp_Product_Insert
         @Name = N'  Cáp sạc USB-C 1m  ',           -- co khoang trang thua: se duoc cat
         @Description = N'Cáp sạc nhanh 20W',
         @Category_ID = 2,
         @Seller_ID = 1,
         @New_Product_ID = @NewID OUTPUT;
    PRINT N'OK: them san pham ID ' + CAST(@NewID AS NVARCHAR(20));
    SELECT Product_ID, Name, Category_ID, Seller_ID FROM dbo.Product WHERE Product_ID = @NewID;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 2. THEM sai: ten rong (ky vong 52101) ---';
BEGIN TRY
    DECLARE @x1 INT;
    EXEC dbo.usp_Product_Insert @Name = N'   ', @Category_ID = 2, @Seller_ID = 1, @New_Product_ID = @x1 OUTPUT;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 3. THEM sai: danh muc khong ton tai (ky vong 52104) ---';
BEGIN TRY
    DECLARE @x2 INT;
    EXEC dbo.usp_Product_Insert @Name = N'Sản phẩm thử', @Category_ID = 999, @Seller_ID = 1, @New_Product_ID = @x2 OUTPUT;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 4. THEM sai: nguoi ban chua dang ky shop (ky vong 52106) ---';
BEGIN TRY
    DECLARE @x3 INT;
    EXEC dbo.usp_Product_Insert @Name = N'Sản phẩm thử', @Category_ID = 2, @Seller_ID = 1000, @New_Product_ID = @x3 OUTPUT;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 5. SUA hop le: doi ten va mo ta san pham vua them ---';
BEGIN TRY
    EXEC dbo.usp_Product_Update
         @Product_ID = @NewID,
         @Name = N'Cáp sạc USB-C 2m',
         @Description = N'Cáp sạc nhanh 65W, dài 2m',
         @Category_ID = 2,
         @Seller_ID = 1;
    PRINT N'OK: da sua san pham ' + CAST(@NewID AS NVARCHAR(20));
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 6. SUA sai: san pham 3 da co don, doi sang shop 2 (ky vong 52110) ---';
BEGIN TRY
    EXEC dbo.usp_Product_Update @Product_ID = 3, @Name = N'Laptop Asus Vivobook 15',
         @Category_ID = 3, @Seller_ID = 2;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 7. SUA sai: san pham khong ton tai (ky vong 52107) ---';
BEGIN TRY
    EXEC dbo.usp_Product_Update @Product_ID = 9999, @Name = N'Abc', @Category_ID = 2, @Seller_ID = 1;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 8. XOA bi chan: san pham 1 da co don va danh gia (ky vong 52108) ---';
BEGIN TRY
    EXEC dbo.usp_Product_Delete @Product_ID = 1;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 9. XOA duoc: san pham vua tao, chua co don/danh gia ---';
BEGIN TRY
    EXEC dbo.usp_Product_Delete @Product_ID = @NewID;
    PRINT N'OK: da xoa san pham ' + CAST(@NewID AS NVARCHAR(20));
    SELECT COUNT(*) AS Bien_the_con_lai FROM dbo.Product_Variant WHERE Product_ID = @NewID;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- 10. XOA bi chan: san pham da tung duoc dat (san pham 3, ky vong 52108) ---';
BEGIN TRY
    EXEC dbo.usp_Product_Delete @Product_ID = 3;
END TRY
BEGIN CATCH
    PRINT N'LOI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;
GO
