const mysql = require('mysql2/promise');

function createPool(name) {
  return mysql.createPool({
    host: process.env.DB_HOST,
    port: Number(process.env.DB_PORT),
    database: process.env.DB_NAME,
    user: process.env[`DB_${name}_USER`],
    password: process.env[`DB_${name}_PASSWORD`],
    charset: 'utf8mb4',
    dateStrings: true,
    connectionLimit: 5
  });
}

module.exports = {
  auth: createPool('AUTH'),           // перевірка входу
  guest: createPool('GUEST'),         // лише читання каталогу
  visitor: createPool('VISITOR'),     // лише внесення: реєстрація та коментарі
  moderator: createPool('MODERATOR'), // читання і запис даних про експонати
  admin: createPool('ADMIN')          // керування користувачами
};
