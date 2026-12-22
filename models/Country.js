const db = require('../config/db');

module.exports = {
  async all() {
    const [rows] = await db.guest.execute('SELECT Id, Name FROM `Country` ORDER BY Name');
    return rows;
  }
};
