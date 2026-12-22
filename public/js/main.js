// Якщо файлу фото немає на диску, показуємо силует літака
function showPlaceholder(img) {
  if (!img.src.endsWith('/img/no-photo.svg')) img.src = '/img/no-photo.svg';
}
document.querySelectorAll('img[data-photo]').forEach((img) => {
  img.addEventListener('error', () => showPlaceholder(img));
  if (img.complete && img.naturalWidth === 0) showPlaceholder(img);
});

// Галерея на сторінці експоната
document.querySelectorAll('.thumbs button').forEach((button) => {
  button.addEventListener('click', () => {
    document.getElementById('main-photo').src = button.dataset.src;
    document.getElementById('photo-caption').textContent = button.dataset.caption;
    document.querySelectorAll('.thumbs button').forEach((b) => b.classList.toggle('on', b === button));
  });
});

// Підтвердження видалення
document.querySelectorAll('form[data-confirm]').forEach((form) => {
  form.addEventListener('submit', (event) => {
    if (!window.confirm(form.dataset.confirm)) event.preventDefault();
  });
});

document.querySelectorAll('select[data-autosubmit]').forEach((select) => {
  select.addEventListener('change', () => select.form.requestSubmit());
});

document.querySelectorAll('[data-back]').forEach((button) => {
  button.addEventListener('click', () => window.history.back());
});
