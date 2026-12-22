const Comment = require('../models/Comment');
const { notFound } = require('../middleware/errors');
const { text, positiveInt, flash } = require('./form');

module.exports = {
  async store(req, res) {
    const aircraftId = positiveInt(req.params.id);
    if (!aircraftId) return notFound(req, res);
    const value = text(req.body.text);
    if (!value || value.length > 1000) {
      flash(req, 'Коментар має містити від 1 до 1000 символів', 'error');
    } else {
      await Comment.create({ userId: req.user.id, aircraftId, text: value });
      flash(req, 'Коментар додано');
    }
    res.redirect(`/aircraft/${aircraftId}#comments`);
  },

  async destroy(req, res) {
    const id = positiveInt(req.params.id);
    const aircraftId = positiveInt(req.params.aircraftId);
    if (!id || !aircraftId) return notFound(req, res);
    await Comment.remove(id);
    flash(req, 'Коментар видалено');
    res.redirect(`/aircraft/${aircraftId}#comments`);
  }
};
