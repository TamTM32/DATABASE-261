// Thong ke "San pham ban chay" (panel Thong ke): goi dbo.sp_SearchProducts (muc 2.3, truy van 2)
// voi sap xep theo so luong da ban va loc theo so don toi thieu.
const express = require('express');
const { getPool, sql } = require('../db');
const { HttpError } = require('../httpErrors');
const { parseOptionalInt } = require('../parse');

const router = express.Router();

// GET /api/reports/top-products?minOrders=1
router.get('/top-products', async (req, res, next) => {
  try {
    const minOrders = parseOptionalInt(req.query.minOrders, 'Số đơn tối thiểu') ?? 1;
    if (minOrders < 1) {
      throw new HttpError(400, 'Số đơn tối thiểu phải là số nguyên từ 1 trở lên.');
    }

    const pool = await getPool();
    const result = await pool.request()
      .input('MinOrders', sql.Int, minOrders)
      .input('SortCrit', sql.VarChar(15), 'BestSelling')
      .input('PageCap', sql.Int, 50)
      .execute('dbo.sp_SearchProducts');

    res.json(result.recordset.map((r) => ({
      productId: r.Product_ID,
      productName: r.Product_Name,
      categoryName: r.Category_Name,
      shopName: r.Shop_Name,
      orderCount: r.Order_Count,
      unitsSold: r.Total_Sold,
      revenue: r.Revenue,
    })));
  } catch (err) {
    next(err);
  }
});

module.exports = { router };
