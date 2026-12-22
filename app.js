const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env'), quiet: true });
const express = require('express');
const session = require('express-session');
const routes = require('./routes');
const { loadUser } = require('./middleware/auth');
const { loadLanguage } = require('./middleware/language');
const { notFound, errorHandler } = require('./middleware/errors');
const helpers = require('./config/helpers');

const app = express();
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));
Object.assign(app.locals, helpers);

app.use(express.static(path.join(__dirname, 'public')));
app.use(express.urlencoded({ extended: true }));
app.use(session({
  secret: process.env.SESSION_SECRET,
  resave: false,
  saveUninitialized: false,
  cookie: { httpOnly: true, sameSite: 'strict', maxAge: 8 * 60 * 60 * 1000 }
}));
app.use((req, res, next) => {
  res.locals.flash = req.session.flash;
  delete req.session.flash;
  res.locals.currentUrl = req.originalUrl;
  next();
});
app.use(loadUser);
app.use(loadLanguage);
app.use(routes);
app.use(notFound);
app.use(errorHandler);

const port = Number(process.env.PORT) || 3000;
app.listen(port, '127.0.0.1', (err) => {
  if (err) {
    console.error(`Не вдалося запустити сайт: ${err.message}`);
    process.exit(1);
  }
  console.log(`Сайт запущено: http://localhost:${port}`);
  console.log('Щоб зупинити, натисніть Ctrl+C');
});
