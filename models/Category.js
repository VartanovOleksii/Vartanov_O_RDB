const db = require('../config/db');

module.exports = {
  // Дерево категорій з рівнем вкладеності (представлення з ЛР4)
  async tree() {
    const [rows] = await db.guest.execute(
      'SELECT Id, ParentId, Name, Level, Path FROM `v_category_tree` ORDER BY Path');
    return rows;
  },

  async find(id) {
    const [rows] = await db.guest.execute(
      'SELECT Id, ParentId, Name FROM `Category` WHERE Id = ?', [id]);
    return rows[0];
  },

  // Ідентифікатори категорії та всіх її підкатегорій
  async subtreeIds(id) {
    const [rows] = await db.guest.execute(
      `WITH RECURSIVE sub (Id) AS (
         SELECT Id FROM \`Category\` WHERE Id = ?
         UNION ALL
         SELECT c.Id FROM \`Category\` AS c JOIN sub AS s ON c.ParentId = s.Id
       )
       SELECT Id FROM sub`, [id]);
    return rows.map((r) => r.Id);
  },

  async create({ name, parentId }) {
    await db.moderator.execute(
      'INSERT INTO `Category` (ParentId, Name) VALUES (?, ?)', [parentId, name]);
  },

  async update(id, { name, parentId }) {
    await db.moderator.execute(
      'UPDATE `Category` SET ParentId = ?, Name = ? WHERE Id = ?', [parentId, name, id]);
  },

  async remove(id) {
    await db.moderator.execute('DELETE FROM `Category` WHERE Id = ?', [id]);
  }
};
