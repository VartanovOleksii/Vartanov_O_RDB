const bcrypt = require('bcryptjs');
const db = require('../config/db');

const AUTH_QUERY = `SELECT u.Id, u.Nickname, u.PasswordHash, r.Name AS Role
                    FROM \`User\` AS u JOIN \`Role\` AS r ON r.Id = u.RoleId`;

module.exports = {
  async findByNickname(nickname) {
    const [rows] = await db.auth.execute(`${AUTH_QUERY} WHERE u.Nickname = ?`, [nickname]);
    return rows[0];
  },

  async findById(id) {
    const [rows] = await db.auth.execute(`${AUTH_QUERY} WHERE u.Id = ?`, [id]);
    return rows[0];
  },

  checkPassword(user, password) {
    return bcrypt.compare(password, user.PasswordHash);
  },

  // Реєстрація: роль не передається, сервер сам призначає visitor
  async register({ nickname, email, password }) {
    const hash = await bcrypt.hash(password, 12);
    await db.visitor.execute(
      'INSERT INTO `User` (Nickname, Email, PasswordHash) VALUES (?, ?, ?)', [nickname, email, hash]);
  },

  async all() {
    const [rows] = await db.admin.execute(
      `SELECT u.Id, u.Nickname, u.Email, u.RegistrationDate, r.Name AS Role,
              (SELECT COUNT(*) FROM \`Comment\` AS cm WHERE cm.UserId = u.Id) AS CommentCount
       FROM \`User\` AS u JOIN \`Role\` AS r ON r.Id = u.RoleId
       ORDER BY r.Id DESC, u.Nickname`);
    return rows;
  },

  async createModerator({ nickname, email, password }) {
    const hash = await bcrypt.hash(password, 12);
    await db.admin.execute(
      `INSERT INTO \`User\` (RoleId, Nickname, Email, PasswordHash)
       SELECT Id, ?, ?, ? FROM \`Role\` WHERE Name = 'moderator'`, [nickname, email, hash]);
  },

  // Процедура з ЛР5 видаляє користувача разом з усіма його коментарями
  async remove(id) {
    const conn = await db.admin.getConnection();
    try {
      await conn.execute('CALL sp_delete_user(?, @deleted)', [id]);
      const [[row]] = await conn.query('SELECT @deleted AS deleted');
      return row.deleted;
    } finally {
      conn.release();
    }
  }
};
