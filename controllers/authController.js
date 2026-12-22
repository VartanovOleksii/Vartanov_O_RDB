const User = require('../models/User');
const { text, accountError, readAccount, formMessage, flash } = require('./form');

// Після входу створюється нова сесія (захист від фіксації сесії)
function signIn(req, userId) {
  const { lang } = req.session;
  return new Promise((resolve, reject) => {
    req.session.regenerate((err) => {
      if (err) return reject(err);
      req.session.userId = userId;
      if (lang) req.session.lang = lang;
      resolve();
    });
  });
}

const HOME = { visitor: '/', moderator: '/manage/aircraft', administrator: '/manage/users' };

module.exports = {
  loginForm(req, res) {
    res.render('auth/login', { title: 'Вхід', nickname: '', error: null });
  },

  async login(req, res) {
    const nickname = text(req.body.nickname);
    const password = typeof req.body.password === 'string' ? req.body.password : '';
    const user = nickname && await User.findByNickname(nickname);
    if (!user || !(await User.checkPassword(user, password))) {
      return res.status(401).render('auth/login', {
        title: 'Вхід', nickname, error: 'Неправильний псевдонім або пароль'
      });
    }
    await signIn(req, user.Id);
    res.redirect(HOME[user.Role] || '/');
  },

  registerForm(req, res) {
    res.render('auth/register', { title: 'Реєстрація', values: {}, error: null });
  },

  async register(req, res) {
    const values = readAccount(req.body);
    let error = accountError(values);
    if (!error && values.password !== req.body.password2) error = 'Паролі не збігаються';
    if (!error) {
      try {
        await User.register(values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return res.status(400).render('auth/register', { title: 'Реєстрація', values, error });
    const user = await User.findByNickname(values.nickname);
    await signIn(req, user.Id);
    flash(req, 'Реєстрацію завершено. Тепер ви можете коментувати експонати');
    res.redirect('/');
  },

  logout(req, res, next) {
    req.session.destroy((err) => (err ? next(err) : res.redirect('/')));
  }
};
