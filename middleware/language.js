const Language = require('../models/Language');

// Мова даних про експонати: ?lang=uk|en|de, вибір запам'ятовується в сесії
async function loadLanguage(req, res, next) {
  const languages = await Language.all();
  const wanted = req.query.lang;
  if (languages.some((l) => l.Code === wanted)) req.session.lang = wanted;
  req.lang = req.session.lang || 'uk';
  res.locals.lang = req.lang;
  res.locals.languages = languages;
  next();
}

module.exports = { loadLanguage };
