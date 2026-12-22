// Перетворює помилки MySQL на зрозумілі повідомлення
function userMessage(err) {
  if (err.userMessage) return err.userMessage;
  if (err.code === 'LIMIT_FILE_SIZE') return 'Файл завеликий: дозволено до 5 МБ';
  switch (err.errno) {
    case 1644: // SIGNAL SQLSTATE '45000' у тригерах і процедурах
      return err.sqlMessage;
    case 1062:
      if (/nickname/i.test(err.sqlMessage)) return 'Такий псевдонім уже зайнято';
      if (/email/i.test(err.sqlMessage)) return 'Користувач із такою адресою вже зареєстрований';
      if (/inventory/i.test(err.sqlMessage)) return 'Експонат із таким інвентарним номером уже є';
      if (/category/i.test(err.sqlMessage)) return 'Категорія з такою назвою вже є';
      return 'Такий запис уже існує';
    case 1451:
      return 'Запис не можна видалити: він використовується в інших даних';
    case 1452:
      return 'Обраного запису більше не існує, оновіть сторінку';
    case 3819: // порушення обмеження CHECK
      return 'Дані не відповідають обмеженням бази даних';
    case 1142:
    case 1143:
    case 1370:
      return 'Сервер бази даних відмовив у доступі до цієї дії';
    default:
      return null;
  }
}

function notFound(req, res) {
  res.status(404).render('message', { title: 'Сторінку не знайдено', text: 'Перевірте адресу або поверніться до каталогу.' });
}

function errorHandler(err, req, res, next) {
  if (res.headersSent) return next(err);
  const text = userMessage(err);
  if (!text) console.error(err);
  const status = err.status || (text ? 400 : 500);
  const locals = { user: null, lang: 'uk', languages: [], flash: null, currentUrl: '/', ...res.locals };
  res.status(status).render('message', {
    ...locals,
    title: 'Не вдалося виконати дію',
    text: text || 'Сталася помилка. Перевірте, чи запущено MySQL і чи правильні дані у файлі .env.'
  });
}

module.exports = { userMessage, notFound, errorHandler };
