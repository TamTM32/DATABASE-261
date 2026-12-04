// Doc cau hinh tu file .env (hoac bien moi truong). Khong ghi mat khau vao ma nguon.
require('dotenv').config();

function required(name) {
  const value = process.env[name];
  if (!value || value.trim() === '') {
    throw new Error(`Thiếu biến cấu hình ${name} trong file .env`);
  }
  return value.trim();
}

function bool(name, defaultValue) {
  const value = process.env[name];
  if (value === undefined || value === '') return defaultValue;
  return ['1', 'true', 'yes'].includes(value.toLowerCase());
}

const config = {
  port: Number(process.env.PORT || 3000),
  frontendDir: process.env.FRONTEND_DIR || '../frontend',
  db: {
    server: required('DB_SERVER'),
    // Bo trong DB_PORT neu dung ten instance (vd localhost\\SQLEXPRESS)
    port: process.env.DB_PORT ? Number(process.env.DB_PORT) : undefined,
    database: process.env.DB_NAME || 'ShopeeDB',
    user: required('DB_USER'),
    password: required('DB_PASSWORD'),
    options: {
      encrypt: bool('DB_ENCRYPT', false),
      trustServerCertificate: bool('DB_TRUST_SERVER_CERT', true),
    },
    pool: { max: 10, min: 0, idleTimeoutMillis: 30000 },
    requestTimeout: 30000,
  },
};

module.exports = config;
