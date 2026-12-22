const Aircraft = require('../models/Aircraft');
const Category = require('../models/Category');
const Country = require('../models/Country');
const Designer = require('../models/Designer');
const Language = require('../models/Language');
const Photo = require('../models/Photo');
const { notFound } = require('../middleware/errors');
const { text, positiveInt, formMessage, flash } = require('./form');

async function readForm(body) {
  const languages = await Language.translations();
  const names = body.trName || {};
  const descriptions = body.trDescription || {};
  return {
    categoryId: positiveInt(body.categoryId),
    countryId: positiveInt(body.countryId),
    inventoryNumber: text(body.inventoryNumber),
    name: text(body.name),
    description: text(body.description),
    releaseYear: positiveInt(body.releaseYear),
    serviceStart: positiveInt(body.serviceStart),
    serviceEnd: positiveInt(body.serviceEnd),
    serviceEndText: text(body.serviceEnd),
    designerIds: [...new Set([].concat(body.designerIds || []).map(positiveInt).filter(Boolean))],
    translations: languages.map((l) => ({
      languageId: l.Id, code: l.Code, name: text(names[l.Code]), description: text(descriptions[l.Code])
    }))
  };
}

function validate(a) {
  if (!a.inventoryNumber || a.inventoryNumber.length > 20) return 'Вкажіть інвентарний номер (до 20 символів)';
  if (!a.name || a.name.length > 100) return 'Вкажіть назву англійською (до 100 символів)';
  if (!a.description || a.description.length > 4000) return 'Вкажіть опис англійською (до 4000 символів)';
  if (!a.categoryId || !a.countryId) return 'Оберіть категорію та країну';
  if (!a.releaseYear || a.releaseYear < 1890) return 'Рік випуску має бути не меншим за 1890';
  if (!a.serviceStart || a.serviceStart < a.releaseYear) return 'Початок експлуатації не може бути раніше року випуску';
  if (a.serviceEndText && (!a.serviceEnd || a.serviceEnd < a.serviceStart)) {
    return 'Кінець експлуатації не може бути раніше її початку';
  }
  if (Math.max(a.releaseYear, a.serviceStart, a.serviceEnd || 0) > 2100) return 'Перевірте введені роки';
  for (const t of a.translations) {
    if (Boolean(t.name) !== Boolean(t.description)) return 'Для перекладу потрібні і назва, і опис';
    if (t.name.length > 100 || t.description.length > 4000) return 'Переклад задовгий';
  }
  return null;
}

// Приводить запис із БД до вигляду, який очікує форма
function toForm(row, languages) {
  return {
    categoryId: row.CategoryId,
    countryId: row.CountryId,
    inventoryNumber: row.InventoryNumber,
    name: row.Name,
    description: row.Description,
    releaseYear: row.ReleaseYear,
    serviceStart: row.ServiceStart,
    serviceEnd: row.ServiceEnd,
    designerIds: row.designerIds,
    translations: languages.map((l) => {
      const t = row.translations.find((x) => x.LanguageId === l.Id) || {};
      return { languageId: l.Id, code: l.Code, name: t.Name, description: t.Description };
    })
  };
}

async function renderForm(res, { id = null, values, error = null, status = 200 }) {
  const [categories, countries, designers, photos] = await Promise.all([
    Category.tree(), Country.all(), Designer.all(), id ? Photo.byAircraft(id) : []
  ]);
  res.status(status).render('aircraft/form', {
    title: id ? 'Редагування експоната' : 'Новий експонат',
    id, values, error, categories, countries, designers, photos
  });
}

module.exports = {
  async index(req, res) {
    res.render('aircraft/index', { title: 'Експонати', rows: await Aircraft.all() });
  },

  async create(req, res) {
    const languages = await Language.translations();
    const values = { designerIds: [], translations: languages.map((l) => ({ languageId: l.Id, code: l.Code })) };
    await renderForm(res, { values });
  },

  async store(req, res) {
    const values = await readForm(req.body);
    let error = validate(values);
    let id;
    if (!error) {
      try {
        id = await Aircraft.create(values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return renderForm(res, { values, error, status: 400 });
    flash(req, 'Експонат додано. Тепер можна завантажити фото');
    res.redirect(`/manage/aircraft/${id}/edit#photos`);
  },

  async edit(req, res) {
    const id = positiveInt(req.params.id);
    const row = id && await Aircraft.find(id);
    if (!row) return notFound(req, res);
    await renderForm(res, { id, values: toForm(row, await Language.translations()) });
  },

  async update(req, res) {
    const id = positiveInt(req.params.id);
    if (!id || !(await Aircraft.find(id))) return notFound(req, res);
    const values = await readForm(req.body);
    let error = validate(values);
    if (!error) {
      try {
        await Aircraft.update(id, values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return renderForm(res, { id, values, error, status: 400 });
    flash(req, 'Зміни збережено');
    res.redirect('/manage/aircraft');
  },

  async destroy(req, res) {
    const id = positiveInt(req.params.id);
    if (!id) return notFound(req, res);
    await Aircraft.remove(id);
    flash(req, 'Експонат видалено');
    res.redirect('/manage/aircraft');
  },

  async addPhoto(req, res) {
    const id = positiveInt(req.params.id);
    if (!id || !(await Aircraft.find(id))) return notFound(req, res);
    if (!req.file) {
      flash(req, 'Оберіть файл із зображенням', 'error');
    } else {
      await Photo.add(id, req.file, text(req.body.caption).slice(0, 200) || null);
      flash(req, 'Фото додано');
    }
    res.redirect(`/manage/aircraft/${id}/edit#photos`);
  },

  async removePhoto(req, res) {
    const photoId = positiveInt(req.params.photoId);
    const photo = photoId && await Photo.find(photoId);
    if (!photo) return notFound(req, res);
    await Photo.remove(photo);
    flash(req, 'Фото видалено');
    res.redirect(`/manage/aircraft/${photo.AircraftId}/edit#photos`);
  }
};
