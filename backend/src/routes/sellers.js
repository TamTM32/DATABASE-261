// Ham 2.4: doanh thu thuan cua shop trong khoang thoi gian, goi dbo.fn_CalculateSellerNetRevenue.
const express = require('express');
const { getPool, sql } = require('../db');
const { HttpError } = require('../httpErrors');
const { parseId, parseOptionalDateTime } = require('../parse');

const router = express.Router();

// GET /api/sellers/:sellerId/net-revenue?from=2026-10-01&to=2026-11-30
router.get('/:sellerId/net-revenue', async (req, res, next) => {
  try {
    const sellerId = parseId(req.params.sellerId, 'sellerId');
    const from = parseOptionalDateTime(req.query.from, 'from', false);
    const to = parseOptionalDateTime(req.query.to, 'to', true);

    const pool = await getPool();
    const result = await pool.request()
      .input('Seller_ID', sql.Int, sellerId)
      .input('FromDate', sql.NVarChar(30), from)
      .input('ToDate', sql.NVarChar(30), to)
      .query(`
        SELECT dbo.fn_CalculateSellerNetRevenue(
                   @Seller_ID,
                   TRY_CAST(@FromDate AS DATETIME2(0)),
                   TRY_CAST(@ToDate AS DATETIME2(0))) AS NetRevenue;`);

    const netRevenue = result.recordset[0].NetRevenue;
    // Ham tra -1 khi shop khong ton tai hoac FromDate > ToDate
    if (netRevenue < 0) {
      throw new HttpError(400,
        'Người bán không tồn tại hoặc khoảng thời gian không hợp lệ (từ ngày phải nhỏ hơn hoặc bằng đến ngày).');
    }

    res.json({ sellerId, from, to, netRevenue });
  } catch (err) {
    next(err);
  }
});

module.exports = { router };
