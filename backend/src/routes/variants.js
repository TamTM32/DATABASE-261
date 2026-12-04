// API sua gia va ton kho cua tung phan loai: goi dbo.usp_Variant_Update.
const express = require('express');
const { getPool, sql } = require('../db');
const { parseId, parseOptionalInt } = require('../parse');

const router = express.Router();

// PUT /api/variants/:variantId  body: { "price": 150000, "stock": 20 }
router.put('/:variantId', async (req, res, next) => {
  try {
    const variantId = parseId(req.params.variantId, 'variantId');
    const body = req.body || {};
    const price = parseOptionalInt(body.price, 'Giá bán');
    const stock = parseOptionalInt(body.stock, 'Tồn kho');

    const pool = await getPool();
    await pool.request()
      .input('Variant_ID', sql.Int, variantId)
      .input('Current_Price', sql.Decimal(15, 0), price)
      .input('Stock_Quantity', sql.Int, stock)
      .execute('dbo.usp_Variant_Update');

    res.json({ message: 'Đã cập nhật phân loại.', variantId });
  } catch (err) {
    next(err);
  }
});

module.exports = { router };
