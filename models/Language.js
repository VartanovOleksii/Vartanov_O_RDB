const db = require('../config/db');

module.exports = {
  async all() {
    const [rows] = await db.guest.execute('SELECT Id, Code, Name FROM `Language` ORDER BY Id');
    return rows;
  },

  // Мови, для яких вводяться переклади (основні дані зберігаються англійською)
  async translations() {
    return (await this.all()).filter((l) => l.Code !== 'en');
  }
};
