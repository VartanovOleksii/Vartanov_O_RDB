const Country = require('../models/Country');
const Designer = require('../models/Designer');
const Language = require('../models/Language');
const { notFound } = require('../middleware/errors');
const { text, positiveInt, formMessage, flash } = require('./form');

async function readForm(body) {
  const names = body.trFullName || {};
  return {
    countryId: positiveInt(body.countryId),
    fullName: text(body.fullName),
    translations: (await Language.translations()).map((l) => ({
      languageId: l.Id, code: l.Code, fullName: text(names[l.Code])
    }))
  };
}

function validate(d) {
  if (!d.fullName || d.fullName.length > 100) return 'Вкажіть ім’я англійською (до 100 символів)';
  if (!d.countryId) return 'Оберіть країну';
  if (d.translations.some((t) => t.fullName.length > 100)) return 'Переклад імені задовгий';
  return null;
}

async function renderForm(res, { id = null, values, error = null, status = 200 }) {
  res.status(status).render('designers/form', {
    title: id ? 'Редагування конструктора' : 'Новий конструктор',
    id, values, error, countries: await Country.all()
  });
}

module.exports = {
  async index(req, res) {
    res.render('designers/index', { title: 'Конструктори', rows: await Designer.all() });
  },

  async create(req, res) {
    const languages = await Language.translations();
    await renderForm(res, { values: { translations: languages.map((l) => ({ languageId: l.Id, code: l.Code })) } });
  },

  async store(req, res) {
    const values = await readForm(req.body);
    let error = validate(values);
    if (!error) {
      try {
        await Designer.save(null, values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return renderForm(res, { values, error, status: 400 });
    flash(req, 'Конструктора додано');
    res.redirect('/manage/designers');
  },

  async edit(req, res) {
    const id = positiveInt(req.params.id);
    const row = id && await Designer.find(id);
    if (!row) return notFound(req, res);
    const languages = await Language.translations();
    await renderForm(res, {
      id,
      values: {
        countryId: row.CountryId,
        fullName: row.FullName,
        translations: languages.map((l) => ({
          languageId: l.Id,
          code: l.Code,
          fullName: (row.translations.find((t) => t.LanguageId === l.Id) || {}).FullName
        }))
      }
    });
  },

  async update(req, res) {
    const id = positiveInt(req.params.id);
    if (!id || !(await Designer.find(id))) return notFound(req, res);
    const values = await readForm(req.body);
    let error = validate(values);
    if (!error) {
      try {
        await Designer.save(id, values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return renderForm(res, { id, values, error, status: 400 });
    flash(req, 'Зміни збережено');
    res.redirect('/manage/designers');
  },

  async destroy(req, res) {
    const id = positiveInt(req.params.id);
    if (!id) return notFound(req, res);
    try {
      await Designer.remove(id);
      flash(req, 'Конструктора видалено');
    } catch (err) {
      if (err.errno !== 1451) throw err;
      flash(req, 'Конструктора не можна видалити: він указаний в експонатах', 'error');
    }
    res.redirect('/manage/designers');
  }
};
