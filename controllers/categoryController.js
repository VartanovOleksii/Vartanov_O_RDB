const Category = require('../models/Category');
const { notFound } = require('../middleware/errors');
const { text, positiveInt, formMessage, flash } = require('./form');

function readForm(body) {
  return { name: text(body.name), parentId: positiveInt(body.parentId) };
}

async function validate(values, id) {
  if (!values.name || values.name.length > 50) return 'Вкажіть назву категорії (до 50 символів)';
  // Категорію не можна перенести в саму себе або у власну підкатегорію
  if (id && values.parentId && (await Category.subtreeIds(id)).includes(values.parentId)) {
    return 'Категорію не можна підпорядкувати самій собі або власній підкатегорії';
  }
  return null;
}

async function renderForm(res, { id = null, values, error = null, status = 200 }) {
  const excluded = id ? await Category.subtreeIds(id) : [];
  const parents = (await Category.tree()).filter((c) => !excluded.includes(c.Id));
  res.status(status).render('categories/form', {
    title: id ? 'Редагування категорії' : 'Нова категорія', id, values, error, parents
  });
}

module.exports = {
  async index(req, res) {
    res.render('categories/index', { title: 'Категорії', rows: await Category.tree() });
  },

  async create(req, res) {
    await renderForm(res, { values: { name: '', parentId: positiveInt(req.query.parent) } });
  },

  async store(req, res) {
    const values = readForm(req.body);
    let error = await validate(values);
    if (!error) {
      try {
        await Category.create(values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return renderForm(res, { values, error, status: 400 });
    flash(req, 'Категорію додано');
    res.redirect('/manage/categories');
  },

  async edit(req, res) {
    const id = positiveInt(req.params.id);
    const row = id && await Category.find(id);
    if (!row) return notFound(req, res);
    await renderForm(res, { id, values: { name: row.Name, parentId: row.ParentId } });
  },

  async update(req, res) {
    const id = positiveInt(req.params.id);
    if (!id || !(await Category.find(id))) return notFound(req, res);
    const values = readForm(req.body);
    let error = await validate(values, id);
    if (!error) {
      try {
        await Category.update(id, values);
      } catch (err) {
        error = formMessage(err);
      }
    }
    if (error) return renderForm(res, { id, values, error, status: 400 });
    flash(req, 'Зміни збережено');
    res.redirect('/manage/categories');
  },

  async destroy(req, res) {
    const id = positiveInt(req.params.id);
    if (!id) return notFound(req, res);
    try {
      await Category.remove(id);
      flash(req, 'Категорію видалено');
    } catch (err) {
      if (err.errno !== 1451) throw err;
      flash(req, 'Категорію не можна видалити: вона містить підкатегорії або експонати', 'error');
    }
    res.redirect('/manage/categories');
  }
};
