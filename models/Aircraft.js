const db = require('../config/db');
const Category = require('./Category');
const Photo = require('./Photo');

const PAGE_SIZE = 9;

// Сортування обирається лише з цього переліку, тому текст запиту не залежить від введення
const SORTS = {
  name: 'v.Name',
  year: 'v.ReleaseYear, v.Name',
  comments: 'v.CommentCount DESC, v.Name'
};

async function saveDesigners(conn, id, designerIds) {
  await conn.execute('DELETE FROM `AircraftDesigner` WHERE AircraftId = ?', [id]);
  for (const designerId of designerIds) {
    await conn.execute(
      'INSERT INTO `AircraftDesigner` (AircraftId, DesignerId) VALUES (?, ?)', [id, designerId]);
  }
}

async function saveTranslations(conn, id, translations) {
  for (const t of translations) {
    if (t.name) {
      await conn.execute(
        `INSERT INTO \`AircraftTranslation\` (AircraftId, LanguageId, Name, Description) VALUES (?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE Name = VALUES(Name), Description = VALUES(Description)`,
        [id, t.languageId, t.name, t.description]);
    } else {
      await conn.execute(
        'DELETE FROM `AircraftTranslation` WHERE AircraftId = ? AND LanguageId = ?', [id, t.languageId]);
    }
  }
}

module.exports = {
  // Каталог: мова, пошук за назвою, категорія з підкатегоріями, сортування, сторінки
  async catalog({ lang, q, categoryId, sort, page }) {
    const where = ['v.LanguageCode = ?'];
    const params = [lang];
    if (q) {
      const like = `%${q.replace(/[\\%_]/g, '\\$&')}%`;
      where.push('(v.Name LIKE ? OR a.Name LIKE ? OR v.InventoryNumber LIKE ? OR v.Designers LIKE ?)');
      params.push(like, like, like, like);
    }
    if (categoryId) {
      const ids = await Category.subtreeIds(categoryId);
      if (!ids.length) return { rows: [], total: 0, pages: 1, page: 1 };
      where.push(`a.CategoryId IN (${ids.map(() => '?').join(', ')})`);
      params.push(...ids);
    }
    const from = `FROM \`v_aircraft_catalog\` AS v
                  JOIN \`Aircraft\` AS a ON a.Id = v.AircraftId
                  WHERE ${where.join(' AND ')}`;
    const [[{ total }]] = await db.guest.execute(`SELECT COUNT(*) AS total ${from}`, params);
    const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));
    const current = Math.min(Math.max(1, page), pages);
    const [rows] = await db.guest.execute(
      `SELECT v.AircraftId, v.InventoryNumber, v.Name, v.CategoryName, v.CountryName,
              v.ReleaseYear, v.CommentCount,
              (SELECT p.FilePath FROM \`Photo\` AS p
               WHERE p.AircraftId = v.AircraftId ORDER BY p.SortOrder LIMIT 1) AS PhotoPath
       ${from}
       ORDER BY ${SORTS[sort] || SORTS.name}
       LIMIT ${PAGE_SIZE} OFFSET ${(current - 1) * PAGE_SIZE}`, params);
    return { rows, total, pages, page: current };
  },

  // Сторінка експоната обраною мовою
  async view(id, lang) {
    const [rows] = await db.guest.execute(
      `SELECT v.*, t.Path AS CategoryPath
       FROM \`v_aircraft_catalog\` AS v
       JOIN \`Aircraft\` AS a ON a.Id = v.AircraftId
       JOIN \`v_category_tree\` AS t ON t.Id = a.CategoryId
       WHERE v.AircraftId = ? AND v.LanguageCode = ?`, [id, lang]);
    return rows[0];
  },

  // Список для модератора
  async all() {
    const [rows] = await db.moderator.execute(
      `SELECT a.Id, a.InventoryNumber, a.Name, a.ReleaseYear, a.CommentCount,
              c.Name AS CategoryName, co.Name AS CountryName,
              (SELECT COUNT(*) FROM \`Photo\` AS p WHERE p.AircraftId = a.Id) AS PhotoCount
       FROM \`Aircraft\` AS a
       JOIN \`Category\` AS c ON c.Id = a.CategoryId
       JOIN \`Country\` AS co ON co.Id = a.CountryId
       ORDER BY a.InventoryNumber`);
    return rows;
  },

  // Дані експоната для форми редагування
  async find(id) {
    const [rows] = await db.moderator.execute(
      `SELECT Id, CategoryId, CountryId, InventoryNumber, Name, Description,
              ReleaseYear, ServiceStart, ServiceEnd
       FROM \`Aircraft\` WHERE Id = ?`, [id]);
    if (!rows[0]) return undefined;
    const [translations] = await db.moderator.execute(
      'SELECT LanguageId, Name, Description FROM `AircraftTranslation` WHERE AircraftId = ?', [id]);
    const [designers] = await db.moderator.execute(
      'SELECT DesignerId FROM `AircraftDesigner` WHERE AircraftId = ?', [id]);
    return { ...rows[0], translations, designerIds: designers.map((d) => d.DesignerId) };
  },

  // Процедура sp_add_aircraft (ЛР5) додає експонат з українським перекладом і пише журнал.
  // Вона має власну транзакцію, тому решта даних зберігається після неї;
  // якщо це не вдалося, доданий експонат видаляється.
  async create(a) {
    const uk = a.translations.find((t) => t.code === 'uk') || {};
    const conn = await db.moderator.getConnection();
    let id = null;
    try {
      await conn.execute('CALL sp_add_aircraft(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, @id)',
        [a.categoryId, a.countryId, a.inventoryNumber, a.name, a.description,
          a.releaseYear, a.serviceStart, a.serviceEnd, uk.name || null, uk.description || null]);
      const [[row]] = await conn.query('SELECT @id AS id');
      id = row.id;
      await conn.beginTransaction();
      await saveDesigners(conn, id, a.designerIds);
      await saveTranslations(conn, id, a.translations);
      await conn.commit();
      return id;
    } catch (err) {
      await conn.rollback();
      if (id) await conn.execute('DELETE FROM `Aircraft` WHERE Id = ?', [id]);
      throw err;
    } finally {
      conn.release();
    }
  },

  async update(id, a) {
    const conn = await db.moderator.getConnection();
    try {
      await conn.beginTransaction();
      await conn.execute(
        `UPDATE \`Aircraft\`
         SET CategoryId = ?, CountryId = ?, InventoryNumber = ?, Name = ?, Description = ?,
             ReleaseYear = ?, ServiceStart = ?, ServiceEnd = ?
         WHERE Id = ?`,
        [a.categoryId, a.countryId, a.inventoryNumber, a.name, a.description,
          a.releaseYear, a.serviceStart, a.serviceEnd, id]);
      await saveDesigners(conn, id, a.designerIds);
      await saveTranslations(conn, id, a.translations);
      await conn.commit();
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }
  },

  // Переклади, фото й коментарі видаляються каскадно за зовнішніми ключами
  async remove(id) {
    await db.moderator.execute('DELETE FROM `Aircraft` WHERE Id = ?', [id]);
    await Photo.removeFolder(id);
  }
};
