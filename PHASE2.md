- Mục 2.1: thủ tục usp_Product_Insert/Update/Delete và kịch bản demo
- Phần mở rộng: usp_Variant_Insert/Update, sửa giá và tồn kho theo phân loại
- Mục 2.3: thêm HAVING và thống kê đơn hàng/doanh thu vào sp_SearchProducts
- Mục 2.4 (hàm thứ nhất): fn_CalculateSellerNetRevenue, hiển thị trên giao diện
- Backend Node.js (Express + mssql): API CRUD sản phẩm, biến thể, truy vấn,
  hàm doanh thu, thống kê sản phẩm bán chạy; ghi sản phẩm và biến thể trong transaction
- Frontend: màn hình doanh thu thuần, bảng sửa giá từng phân loại, panel sản phẩm bán chạy
- Sửa kiểu tham số @Category_Name trong sp_SearchProducts