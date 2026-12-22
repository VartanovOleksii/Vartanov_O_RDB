const ROLE_NAMES = { visitor: 'Відвідувач', moderator: 'Модератор', administrator: 'Адміністратор' };

module.exports = {
  roleName: (role) => ROLE_NAMES[role] || role,

    // форматування дати у вигляді "дд.мм.рррр, гг:хх"
  formatDate(value) {
    const [date, time] = value.split(' ');
    return `${date.split('-').reverse().join('.')}, ${time.slice(0, 5)}`;
  },

  // Адреса поточної сторінки з іншою мовою даних
  langUrl(currentUrl, code) {
    const url = new URL(currentUrl, 'http://localhost');
    url.searchParams.set('lang', code);
    return url.pathname + url.search;
  },

  // Назва категорії з відступом для випадного списку
  indent: (category) => `${'\u00a0\u00a0\u00a0\u00a0'.repeat(category.Level)}${category.Name}`
};
