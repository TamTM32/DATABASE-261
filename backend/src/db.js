// Mot pool ket noi dung chung cho ca ung dung, mo khi goi API dau tien.
const sql = require('mssql');
const config = require('./config');

let poolPromise = null;

function getPool() {
  if (!poolPromise) {
    poolPromise = new sql.ConnectionPool(config.db)
      .connect()
      .catch((err) => {
        // Cho phep thu ket noi lai o request sau neu lan nay that bai
        poolPromise = null;
        throw err;
      });
  }
  return poolPromise;
}

// Chay mot nhom thao tac trong mot transaction: loi o bat ky buoc nao -> rollback tat ca.
async function withTransaction(work) {
  const pool = await getPool();
  const transaction = new sql.Transaction(pool);
  await transaction.begin();
  try {
    const result = await work(transaction);
    await transaction.commit();
    return result;
  } catch (err) {
    // Thu tuc SQL co the da rollback san; khi do rollback o day se bao loi, bo qua
    await transaction.rollback().catch(() => {});
    throw err;
  }
}

async function closePool() {
  if (poolPromise) {
    const pool = await poolPromise;
    await pool.close();
    poolPromise = null;
  }
}

module.exports = { sql, getPool, withTransaction, closePool };
