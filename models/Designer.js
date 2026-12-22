const db = require('../config/db');

async function saveTranslations(conn, id, translations) {
  for (const t of translations) {
    if (t.fullName) {
      await conn.execute(
        `INSERT INTO \`DesignerTranslation\` (DesignerId, LanguageId, FullName) VALUES (?, ?, ?)
         ON DUPLICATE KEY UPDATE FullName = VALUES(FullName)`, [id, t.languageId, t.fullName]);
    } else {
      await conn.execute(
        'DELETE FROM `DesignerTranslation` WHERE DesignerId = ? AND LanguageId = ?', [id, t.languageId]);
    }
  }
}

module.exports = {
  async all() {
    const [rows] = await db.guest.execute(
      `SELECT d.Id, d.FullName, c.Name AS CountryName, COUNT(ad.AircraftId) AS AircraftCount
       FROM \`Designer\` AS d
       JOIN \`Country\` AS c ON c.Id = d.CountryId
       LEFT JOIN \`AircraftDesigner\` AS ad ON ad.DesignerId = d.Id
       GROUP BY d.Id, d.FullName, c.Name
       ORDER BY d.FullName`);
    return rows;
  },

  async find(id) {
    const [rows] = await db.guest.execute(
      'SELECT Id, CountryId, FullName FROM `Designer` WHERE Id = ?', [id]);
    if (!rows[0]) return undefined;
    const [tr] = await db.guest.execute(
      'SELECT LanguageId, FullName FROM `DesignerTranslation` WHERE DesignerId = ?', [id]);
    return { ...rows[0], translations: tr };
  },

  // id = null - додавання, інакше зміна. Усі дії виконуються в одній транзакції
  async save(id, { countryId, fullName, translations }) {
    const conn = await db.moderator.getConnection();
    try {
      await conn.beginTransaction();
      if (id) {
        await conn.execute(
          'UPDATE `Designer` SET CountryId = ?, FullName = ? WHERE Id = ?', [countryId, fullName, id]);
      } else {
        const [res] = await conn.execute(
          'INSERT INTO `Designer` (CountryId, FullName) VALUES (?, ?)', [countryId, fullName]);
        id = res.insertId;
      }
      await saveTranslations(conn, id, translations);
      await conn.commit();
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }
  },

  async remove(id) {
    await db.moderator.execute('DELETE FROM `Designer` WHERE Id = ?', [id]);
  }
};
