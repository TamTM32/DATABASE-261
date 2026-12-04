/* =====================================================================
   BTL2 - Muc 2.1: thu tuc Them / Sua / Xoa tren MOT bang: dbo.Product
   Nguoi thuc hien: Kiet (backend)

   Hop voi: V2-shopee_schema.sql (phan 1). Chay sau schema, H2_seed.sql.
   Quy uoc loi: THROW 52101..52110 (cac ma 52020-52022 da dung trong
   sp_SearchProducts nen khong dung lai).

   Ba thu tuc chi thao tac tren bang Product. Bang con (Product_Variant,
   Product_Image) duoc xoa/giu theo khoa ngoai (ON DELETE CASCADE) va
   KHONG duoc chinh sua truc tiep o day.
   Average_Rating la thuoc tinh dan xuat (do trigger H1 cap nhat), nen
   cac thu tuc nay KHONG ghi cot nay.

   Thu tuc phu dbo.usp_Product_ValidateInput kiem tra du lieu dung chung
   cho Insert va Update (khong ghi du lieu).
   ===================================================================== */
USE ShopeeDB;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   0. Thu tuc phu: kiem tra du lieu hop le cho Product
   Ma loi:
     52101  Ten rong
     52102  Ten qua 200 ky tu
     52103  Chua chon danh muc
     52104  Danh muc khong ton tai
     52105  Chua chon nguoi ban
     52106  Nguoi ban chua dang ky shop (khong co trong bang Seller)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Product_ValidateInput
    @Name         NVARCHAR(MAX),
    @Category_ID INT,
    @Seller_ID    INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @msg NVARCHAR(2048);

    -- Ten: bat buoc, sau khi cat khoang trang; toi da 200 ky tu (theo NVARCHAR(200))
    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 52101, N'Tên sản phẩm không được để trống.', 1;

    IF LEN(@Name) > 200
    BEGIN
        SET @msg = N'Tên sản phẩm dài ' + CAST(LEN(@Name) AS NVARCHAR(20))
                 + N' ký tự; tối đa 200 ký tự.';
        THROW 52102, @msg, 1;
    END;

    -- Danh muc: bat buoc va phai ton tai (FK Product -> Category)
    IF @Category_ID IS NULL
        THROW 52103, N'Phải chọn danh mục cho sản phẩm.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Category WHERE Category_ID = @Category_ID)
    BEGIN
        SET @msg = N'Danh mục ID ' + CAST(@Category_ID AS NVARCHAR(20)) + N' không tồn tại.';
        THROW 52104, @msg, 1;
    END;

    -- Nguoi ban: bat buoc va phai la Seller (FK Product -> Seller)
    IF @Seller_ID IS NULL
        THROW 52105, N'Phải chọn người bán (shop) cho sản phẩm.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Seller WHERE User_ID = @Seller_ID)
    BEGIN
        SET @msg = N'Người bán ID ' + CAST(@Seller_ID AS NVARCHAR(20))
                 + N' chưa đăng ký shop (không có trong bảng Seller).';
        THROW 52106, @msg, 1;
    END;
END;
GO

/* ---------------------------------------------------------------------
   1. THEM (INSERT) san pham moi
   Tra ve @New_Product_ID.
   Luu y: moi san pham can >= 1 bien thao tac (Product_Variant) theo
   semantic_constraints_v2 nhung khong kiem tra duoc luc INSERT; bien the
   duoc them bang thao tac rieng tren Product_Variant.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Product_Insert
    @Name           NVARCHAR(MAX),
    @Description    NVARCHAR(MAX) = NULL,
    @Category_ID    INT,
    @Seller_ID      INT,
    @New_Product_ID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SET @Name        = LTRIM(RTRIM(@Name));
        SET @Description = NULLIF(LTRIM(RTRIM(@Description)), N'');

        EXEC dbo.usp_Product_ValidateInput @Name, @Category_ID, @Seller_ID;

        BEGIN TRANSACTION;
            INSERT INTO dbo.Product (Name, Description, Category_ID, Seller_ID)
            VALUES (@Name, @Description, @Category_ID, @Seller_ID);

            SET @New_Product_ID = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   2. SUA (UPDATE) thong tin san pham
   Ghi de toan bo cac truong nghiep vu: Name, Description, Category_ID, Seller_ID.
   Quy tac nghiep vu bo sung:
     - Khong duoc doi Seller_ID neu san pham da nam trong don hang:
       doanh thu lich su cua shop cu se bi chuyen sang shop moi.
   Ma loi: 52107 khong tim thay san pham; 52110 doi chu shop khi da co don.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Product_Update
    @Product_ID   INT,
    @Name         NVARCHAR(MAX),
    @Description  NVARCHAR(MAX) = NULL,
    @Category_ID  INT,
    @Seller_ID    INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @msg NVARCHAR(2048);
    DECLARE @Old_Seller_ID INT;
    DECLARE @OrderLines INT;

    BEGIN TRY
        SET @Name        = LTRIM(RTRIM(@Name));
        SET @Description = NULLIF(LTRIM(RTRIM(@Description)), N'');

        IF @Product_ID IS NULL
            THROW 52107, N'Thiếu mã sản phẩm cần sửa.', 1;

        SELECT @Old_Seller_ID = Seller_ID
        FROM dbo.Product
        WHERE Product_ID = @Product_ID;

        IF @Old_Seller_ID IS NULL
        BEGIN
            SET @msg = N'Không tìm thấy sản phẩm ID ' + CAST(@Product_ID AS NVARCHAR(20)) + N'.';
            THROW 52107, @msg, 1;
        END;

        EXEC dbo.usp_Product_ValidateInput @Name, @Category_ID, @Seller_ID;

        IF @Seller_ID <> @Old_Seller_ID
        BEGIN
            SELECT @OrderLines = COUNT(*)
            FROM dbo.Order_Detail AS od
            INNER JOIN dbo.Product_Variant AS pv ON pv.Variant_ID = od.Variant_ID
            WHERE pv.Product_ID = @Product_ID;

            IF @OrderLines > 0
            BEGIN
                SET @msg = N'Không thể đổi người bán: sản phẩm đã có '
                         + CAST(@OrderLines AS NVARCHAR(20))
                         + N' dòng đơn hàng; doanh thu lịch sử gắn với shop cũ.';
                THROW 52110, @msg, 1;
            END;
        END;

        BEGIN TRANSACTION;
            UPDATE dbo.Product
            SET Name        = @Name,
                Description = @Description,
                Category_ID = @Category_ID,
                Seller_ID   = @Seller_ID
            WHERE Product_ID = @Product_ID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   3. XOA (DELETE) san pham
   Muc dich: go bo san pham tao nham hoac ngung ban KHI CHUA PHAT SINH
   giao dich. Lich su don hang va danh gia la du lieu doanh thu/uy tin
   cua shop nen khong duoc xoa.
   Duoc xoa khi: chua co dong don hang nao (ke ca don da huy) VA chua co
   danh gia nao.
   Khi xoa duoc, cac bien the va anh (Product_Variant, Product_Image) bi
   xoa theo CASCADE.
   Ma loi: 52107 khong tim thay; 52108 co dong don hang; 52109 co danh gia.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_Product_Delete
    @Product_ID INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @msg NVARCHAR(2048);
    DECLARE @OrderLines INT;
    DECLARE @ReviewCount INT;

    BEGIN TRY
        IF @Product_ID IS NULL
            THROW 52107, N'Thiếu mã sản phẩm cần xóa.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Product WHERE Product_ID = @Product_ID)
        BEGIN
            SET @msg = N'Không tìm thấy sản phẩm ID ' + CAST(@Product_ID AS NVARCHAR(20)) + N'.';
            THROW 52107, @msg, 1;
        END;

        SELECT @OrderLines = COUNT(*)
        FROM dbo.Order_Detail AS od
        INNER JOIN dbo.Product_Variant AS pv ON pv.Variant_ID = od.Variant_ID
        WHERE pv.Product_ID = @Product_ID;

        IF @OrderLines > 0
        BEGIN
            SET @msg = N'Không thể xóa: sản phẩm đã có '
                     + CAST(@OrderLines AS NVARCHAR(20))
                     + N' dòng trong đơn hàng. Đơn hàng là lịch sử giao dịch, không xóa.';
            THROW 52108, @msg, 1;
        END;

        SELECT @ReviewCount = COUNT(*)
        FROM dbo.Review
        WHERE Product_ID = @Product_ID;

        IF @ReviewCount > 0
        BEGIN
            SET @msg = N'Không thể xóa: sản phẩm đã có '
                     + CAST(@ReviewCount AS NVARCHAR(20))
                     + N' đánh giá của người mua. Cần giữ đánh giá để minh bạch.';
            THROW 52109, @msg, 1;
        END;

        BEGIN TRANSACTION;
            DELETE FROM dbo.Product WHERE Product_ID = @Product_ID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
