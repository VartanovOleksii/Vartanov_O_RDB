const fs = require('fs/promises');
const path = require('path');
const db = require('../config/db');

const PUBLIC_DIR = path.join(__dirname, '..', 'public');

// Файли зберігаються на диску, у таблиці Photo - лише шлях до них
module.exports = {
  async byAircraft(aircraftId) {
    const [rows] = await db.guest.execute(
      'SELECT Id, FilePath, Caption, SortOrder FROM `Photo` WHERE AircraftId = ? ORDER BY SortOrder',
      [aircraftId]);
    return rows;
  },

  async find(id) {
    const [rows] = await db.guest.execute(
      'SELECT Id, AircraftId, FilePath FROM `Photo` WHERE Id = ?', [id]);
    return rows[0];
  },

  async add(aircraftId, file, caption) {
    const [[row]] = await db.moderator.execute(
      'SELECT COALESCE(MAX(SortOrder), 0) + 1 AS NextOrder FROM `Photo` WHERE AircraftId = ?', [aircraftId]);
    const filePath = `photos/aircraft/${aircraftId}/${file.filename}`;
    const target = path.join(PUBLIC_DIR, filePath);
    await fs.mkdir(path.dirname(target), { recursive: true });
    await fs.copyFile(file.path, target);
    await fs.rm(file.path, { force: true });
    try {
      await db.moderator.execute(
        'INSERT INTO `Photo` (AircraftId, FilePath, Caption, SortOrder) VALUES (?, ?, ?, ?)',
        [aircraftId, filePath, caption, row.NextOrder]);
    } catch (err) {
      await fs.rm(target, { force: true });
      throw err;
    }
  },

  async remove(photo) {
    await db.moderator.execute('DELETE FROM `Photo` WHERE Id = ?', [photo.Id]);
    await fs.rm(path.join(PUBLIC_DIR, photo.FilePath), { force: true });
  },

  async removeFolder(aircraftId) {
    await fs.rm(path.join(PUBLIC_DIR, 'photos', 'aircraft', String(aircraftId)),
      { recursive: true, force: true });
  }
};
