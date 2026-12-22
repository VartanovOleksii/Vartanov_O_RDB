const User = require('../models/User');
const { notFound } = require('../middleware/errors');
const { positiveInt, accountError, readAccount, formMessage, flash } = require('./form');

module.exports = {
  async index(req, res) {
    res.render('users/index', { title: 'Користувачі', rows: await User.all() });
  },

  createModerator(req, res) {
    res.render('users/form', { title: 'Новий модератор', values: {}, error: null });
  },

  async storeModerator(req, res) {
    const values = readAccount(req.body);
    let error = accountError(values);
    if (!error) {
      try {
        await User.createModerator(values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return res.status(400).render('users/form', { title: 'Новий модератор', values, error });
    flash(req, `Модератора ${values.nickname} створено`);
    res.redirect('/manage/users');
  },

  async destroy(req, res) {
    const id = positiveInt(req.params.id);
    const target = id && await User.findById(id);
    if (!target) return notFound(req, res);
    if (target.Role === 'administrator') {
      flash(req, 'Адміністратора не можна видалити через сайт', 'error');
    } else {
      const comments = await User.remove(id);
      flash(req, `Користувача ${target.Nickname} видалено. Видалено коментарів: ${comments}`);
    }
    res.redirect('/manage/users');
  }
};
