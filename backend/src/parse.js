// Kiem tra kieu du lieu o muc HTTP (so nguyen, ngay, chuoi). Rang buoc nghiep vu
// (ten rong, danh muc ton tai, ...) duoc kiem tra trong thu tuc SQL.
const { HttpError } = require('./httpErrors');

function parseId(value, fieldName) {
  const n = Number(value);
  if (!Number.isInteger(n) || n <= 0) {
    throw new HttpError(400, `${fieldName} phải là số nguyên dương.`);
  }
  return n;
}

// Tra ve null neu gia tri bo trong, nguoc lai phai la so nguyen duong
function parseOptionalId(value, fieldName) {
  if (value === undefined || value === null || value === '') return null;
  return parseId(value, fieldName);
}

// So nguyen tuy chon (gia ban, ton kho). Rong -> null; khac so nguyen -> 400.
function parseOptionalInt(value, fieldName) {
  if (value === undefined || value === null || value === '') return null;
  const n = Number(value);
  if (!Number.isInteger(n)) {
    throw new HttpError(400, `${fieldName} phải là số nguyên.`);
  }
  return n;
}

function parseOptionalText(value) {
  if (value === undefined || value === null) return null;
  return String(value);
}

// Cho phep 'YYYY-MM-DD' hoac 'YYYY-MM-DD HH:mm[:ss]'. Ngay don (khong gio)
// duoc bo sung: from = 00:00:00, to = 23:59:59 (de bao gom ca ngay).
function parseOptionalDateTime(value, fieldName, isEnd) {
  if (value === undefined || value === null || value === '') return null;
  const text = String(value).trim();
  const dateOnly = /^\d{4}-\d{2}-\d{2}$/;
  const dateTime = /^\d{4}-\d{2}-\d{2} \d{2}:\d{2}(:\d{2})?$/;
  if (dateOnly.test(text)) return `${text} ${isEnd ? '23:59:59' : '00:00:00'}`;
  if (dateTime.test(text)) return text.length === 16 ? `${text}:00` : text;
  throw new HttpError(400, `${fieldName} phải có dạng YYYY-MM-DD hoặc YYYY-MM-DD HH:mm:ss.`);
}

module.exports = { parseId, parseOptionalId, parseOptionalInt, parseOptionalText, parseOptionalDateTime };
