const Aircraft = require('../models/Aircraft');
const Category = require('../models/Category');
const Comment = require('../models/Comment');
const Photo = require('../models/Photo');
const { notFound } = require('../middleware/errors');
const { text, positiveInt } = require('./form');

module.exports = {
  // Каталог експонатів
  async index(req, res) {
    const filter = {
      q: text(req.query.q).slice(0, 100),
      categoryId: positiveInt(req.query.category),
      sort: text(req.query.sort) || 'name'
    };
    const [result, categories] = await Promise.all([
      Aircraft.catalog({ ...filter, lang: req.lang, page: positiveInt(req.query.page) || 1 }),
      Category.tree()
    ]);
    // Адреса каталогу зі збереженням решти умов відбору
    const link = (changes) => {
      const p = { q: filter.q, category: filter.categoryId, sort: filter.sort, ...changes };
      if (p.sort === 'name') delete p.sort;
      const query = new URLSearchParams(Object.entries(p).filter(([, v]) => v)).toString();
      return query ? `/?${query}` : '/';
    };
    res.render('catalog/index', { title: 'Каталог експонатів', result, categories, filter, link });
  },

  // Сторінка експоната
  async show(req, res) {
    const id = positiveInt(req.params.id);
    const aircraft = id && await Aircraft.view(id, req.lang);
    if (!aircraft) return notFound(req, res);
    const [photos, comments] = await Promise.all([Photo.byAircraft(id), Comment.byAircraft(id)]);
    res.render('catalog/show', { title: aircraft.Name, aircraft, photos, comments });
  }
};
