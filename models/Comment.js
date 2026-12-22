const db = require('../config/db');

module.exports = {
  async byAircraft(aircraftId) {
    const [rows] = await db.guest.execute(
      `SELECT CommentId, Nickname, Text, CreatedAt FROM \`v_comment_feed\`
       WHERE AircraftId = ? ORDER BY CreatedAt DESC, CommentId DESC`, [aircraftId]);
    return rows;
  },

  async create({ userId, aircraftId, text }) {
    await db.visitor.execute(
      'INSERT INTO `Comment` (UserId, AircraftId, Text) VALUES (?, ?, ?)', [userId, aircraftId, text]);
  },

  async remove(id) {
    await db.moderator.execute('DELETE FROM `Comment` WHERE Id = ?', [id]);
  }
};
