// Спільні функції перевірки введених даних
const { userMessage } = require('../middleware/errors');

const text = (value) => (typeof value === 'string' ? value.trim() : '');
const positiveInt = (value) => (/^[1-9]\d{0,8}$/.test(text(value)) ? Number(value) : null);

// Перевіряє дані нового користувача, повертає текст помилки або null
function accountError({ nickname, email, password }) {
  if (nickname.length < 3 || nickname.length > 30) return 'Псевдонім має містити від 3 до 30 символів';
  if (email.length > 100 || !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return 'Введіть правильну адресу електронної пошти';
  if (password.length < 8) return 'Пароль має містити щонайменше 8 символів';
  if (Buffer.byteLength(password) > 72) return 'Пароль задовгий';
  return null;
}

function readAccount(body) {
  return {
    nickname: text(body.nickname),
    email: text(body.email),
    password: typeof body.password === 'string' ? body.password : ''
  };
}

// Помилку введення показуємо у формі, решту передаємо загальному обробнику
function formMessage(err) {
  const message = userMessage(err);
  if (!message) throw err;
  return message;
}

function flash(req, value, type = 'success') {
  req.session.flash = { type, text: value };
}

module.exports = { text, positiveInt, accountError, readAccount, formMessage, flash };
