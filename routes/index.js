const express = require('express');
const { requireRole } = require('../middleware/auth');
const upload = require('../middleware/upload');
const catalog = require('../controllers/catalogController');
const auth = require('../controllers/authController');
const comments = require('../controllers/commentController');
const aircraft = require('../controllers/aircraftController');
const categories = require('../controllers/categoryController');
const designers = require('../controllers/designerController');
const users = require('../controllers/userController');

const router = express.Router();
const visitor = requireRole('visitor');
const moderator = requireRole('moderator');
const admin = requireRole('administrator');

// Гість
router.get('/', catalog.index);
router.get('/aircraft/:id', catalog.show);
router.get('/login', auth.loginForm);
router.post('/login', auth.login);
router.get('/register', auth.registerForm);
router.post('/register', auth.register);
router.post('/logout', auth.logout);

// Відвідувач
router.post('/aircraft/:id/comments', visitor, comments.store);

// Модератор
router.post('/aircraft/:aircraftId/comments/:id/delete', moderator, comments.destroy);

router.get('/manage/aircraft', moderator, aircraft.index);
router.get('/manage/aircraft/new', moderator, aircraft.create);
router.post('/manage/aircraft', moderator, aircraft.store);
router.get('/manage/aircraft/:id/edit', moderator, aircraft.edit);
router.post('/manage/aircraft/:id', moderator, aircraft.update);
router.post('/manage/aircraft/:id/delete', moderator, aircraft.destroy);
router.post('/manage/aircraft/:id/photos', moderator, upload.single('photo'), aircraft.addPhoto);
router.post('/manage/photos/:photoId/delete', moderator, aircraft.removePhoto);

router.get('/manage/categories', moderator, categories.index);
router.get('/manage/categories/new', moderator, categories.create);
router.post('/manage/categories', moderator, categories.store);
router.get('/manage/categories/:id/edit', moderator, categories.edit);
router.post('/manage/categories/:id', moderator, categories.update);
router.post('/manage/categories/:id/delete', moderator, categories.destroy);

router.get('/manage/designers', moderator, designers.index);
router.get('/manage/designers/new', moderator, designers.create);
router.post('/manage/designers', moderator, designers.store);
router.get('/manage/designers/:id/edit', moderator, designers.edit);
router.post('/manage/designers/:id', moderator, designers.update);
router.post('/manage/designers/:id/delete', moderator, designers.destroy);

// Адміністратор
router.get('/manage/users', admin, users.index);
router.get('/manage/users/new', admin, users.createModerator);
router.post('/manage/users', admin, users.storeModerator);
router.post('/manage/users/:id/delete', admin, users.destroy);

module.exports = router;
