const crypto = require('crypto');
const os = require('os');
const path = require('path');
const multer = require('multer');

const TYPES = { 'image/jpeg': '.jpg', 'image/png': '.png', 'image/webp': '.webp' };

// Ім'я файлу генерується випадково, ім'я від користувача не використовується
module.exports = multer({
  storage: multer.diskStorage({
    destination: path.join(os.tmpdir()),
    filename: (req, file, cb) => cb(null, crypto.randomUUID() + TYPES[file.mimetype])
  }),
  limits: { fileSize: 5 * 1024 * 1024, files: 1 },
  fileFilter(req, file, cb) {
    if (TYPES[file.mimetype]) return cb(null, true);
    const err = new Error('Дозволено лише зображення JPG, PNG або WEBP');
    err.userMessage = err.message;
    cb(err);
  }
});
