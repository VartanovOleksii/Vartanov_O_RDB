const User = require('../models/User');

// Роль щоразу читається з БД, тому видалений користувач одразу втрачає доступ
async function loadUser(req, res, next) {
  res.locals.user = null;
  if (req.session.userId) {
    const user = await User.findById(req.session.userId);
    if (user) {
      req.user = { id: user.Id, nickname: user.Nickname, role: user.Role };
      res.locals.user = req.user;
    } else {
      delete req.session.userId;
    }
  }
  next();
}

function requireRole(role) {
  return (req, res, next) => {
    if (!req.user) {
      req.session.flash = { type: 'error', text: 'Увійдіть, щоб продовжити' };
      return res.redirect('/login');
    }
    if (req.user.role !== role) {
      return res.status(403).render('message', {
        title: 'Доступ заборонено',
        text: 'Ця сторінка недоступна для вашої ролі.'
      });
    }
    next();
  };
}

module.exports = { loadUser, requireRole };
