-- Робоча база даних «Авіаційний музей»
-- Автор: Вартанов О.О., 632п. СКБД MySQL 8.0.16+ або MariaDB 10.4+ (XAMPP)
-- Імпорт у phpMyAdmin: вкладка «Імпорт» -> обрати цей файл -> «Вперед».

DROP DATABASE IF EXISTS aviation_museum;
CREATE DATABASE aviation_museum
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE aviation_museum;

-- ---------------------------------------------------------------- довідники
CREATE TABLE `Language` (
  Id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  Code CHAR(2) CHARACTER SET ascii NOT NULL,
  Name VARCHAR(30)  NOT NULL,
  PRIMARY KEY (Id),
  UNIQUE KEY uq_language_code (Code),
  CONSTRAINT chk_language_code CHECK (Code REGEXP '^[a-z]{2}$')
) ENGINE=InnoDB;

CREATE TABLE `Country` (
  Id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  Name VARCHAR(60)  NOT NULL,
  PRIMARY KEY (Id),
  UNIQUE KEY uq_country_name (Name)
) ENGINE=InnoDB;

CREATE TABLE `CountryTranslation` (
  CountryId  INT UNSIGNED NOT NULL,
  LanguageId INT UNSIGNED NOT NULL,
  Name       VARCHAR(60)  NOT NULL,
  PRIMARY KEY (CountryId, LanguageId),
  CONSTRAINT fk_ct_country  FOREIGN KEY (CountryId)  REFERENCES `Country`(Id)  ON DELETE CASCADE,
  CONSTRAINT fk_ct_language FOREIGN KEY (LanguageId) REFERENCES `Language`(Id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Динамічна ієрархія категорій: ParentId посилається на цю ж таблицю
CREATE TABLE `Category` (
  Id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  ParentId INT UNSIGNED NULL,
  Name     VARCHAR(50)  NOT NULL,
  PRIMARY KEY (Id),
  UNIQUE KEY uq_category_name (Name),
  CONSTRAINT fk_category_parent FOREIGN KEY (ParentId) REFERENCES `Category`(Id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------- експонати
CREATE TABLE `Aircraft` (
  Id              INT UNSIGNED      NOT NULL AUTO_INCREMENT,
  CategoryId      INT UNSIGNED      NOT NULL,
  CountryId       INT UNSIGNED      NOT NULL,
  InventoryNumber VARCHAR(20)       NOT NULL,
  Name            VARCHAR(100)      NOT NULL,
  Description     TEXT              NOT NULL,
  ReleaseYear     SMALLINT UNSIGNED NOT NULL,
  ServiceStart    SMALLINT UNSIGNED NOT NULL,
  ServiceEnd      SMALLINT UNSIGNED NULL,
  PRIMARY KEY (Id),
  UNIQUE KEY uq_aircraft_inventory (InventoryNumber),
  CONSTRAINT fk_aircraft_category FOREIGN KEY (CategoryId) REFERENCES `Category`(Id) ON DELETE RESTRICT,
  CONSTRAINT fk_aircraft_country  FOREIGN KEY (CountryId)  REFERENCES `Country`(Id)  ON DELETE RESTRICT,
  CONSTRAINT chk_aircraft_descr   CHECK (CHAR_LENGTH(Description) <= 4000),
  CONSTRAINT chk_aircraft_year    CHECK (ReleaseYear BETWEEN 1890 AND 2100),
  CONSTRAINT chk_aircraft_start   CHECK (ServiceStart >= ReleaseYear),
  CONSTRAINT chk_aircraft_end     CHECK (ServiceEnd IS NULL OR ServiceEnd >= ServiceStart)
) ENGINE=InnoDB;

CREATE TABLE `AircraftTranslation` (
  AircraftId  INT UNSIGNED NOT NULL,
  LanguageId  INT UNSIGNED NOT NULL,
  Name        VARCHAR(100) NOT NULL,
  Description TEXT         NOT NULL,
  PRIMARY KEY (AircraftId, LanguageId),
  CONSTRAINT fk_at_aircraft FOREIGN KEY (AircraftId) REFERENCES `Aircraft`(Id) ON DELETE CASCADE,
  CONSTRAINT fk_at_language FOREIGN KEY (LanguageId) REFERENCES `Language`(Id) ON DELETE CASCADE,
  CONSTRAINT chk_at_descr CHECK (CHAR_LENGTH(Description) <= 4000)
) ENGINE=InnoDB;

CREATE TABLE `Designer` (
  Id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  CountryId INT UNSIGNED NOT NULL,
  FullName  VARCHAR(100) NOT NULL,
  PRIMARY KEY (Id),
  CONSTRAINT fk_designer_country FOREIGN KEY (CountryId) REFERENCES `Country`(Id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE `DesignerTranslation` (
  DesignerId INT UNSIGNED NOT NULL,
  LanguageId INT UNSIGNED NOT NULL,
  FullName   VARCHAR(100) NOT NULL,
  PRIMARY KEY (DesignerId, LanguageId),
  CONSTRAINT fk_dt_designer FOREIGN KEY (DesignerId) REFERENCES `Designer`(Id) ON DELETE CASCADE,
  CONSTRAINT fk_dt_language FOREIGN KEY (LanguageId) REFERENCES `Language`(Id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE `AircraftDesigner` (
  AircraftId INT UNSIGNED NOT NULL,
  DesignerId INT UNSIGNED NOT NULL,
  PRIMARY KEY (AircraftId, DesignerId),
  CONSTRAINT fk_ad_aircraft FOREIGN KEY (AircraftId) REFERENCES `Aircraft`(Id) ON DELETE CASCADE,
  CONSTRAINT fk_ad_designer FOREIGN KEY (DesignerId) REFERENCES `Designer`(Id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE `Photo` (
  Id         INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  AircraftId INT UNSIGNED     NOT NULL,
  FilePath   VARCHAR(255)     NOT NULL,
  Caption    VARCHAR(200)     NULL,
  SortOrder  TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (Id),
  UNIQUE KEY uq_photo_order (AircraftId, SortOrder),
  CONSTRAINT fk_photo_aircraft FOREIGN KEY (AircraftId) REFERENCES `Aircraft`(Id) ON DELETE CASCADE,
  CONSTRAINT chk_photo_order CHECK (SortOrder >= 1)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------- користувачі
CREATE TABLE `Role` (
  Id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  Name VARCHAR(20)  NOT NULL,
  PRIMARY KEY (Id),
  UNIQUE KEY uq_role_name (Name)
) ENGINE=InnoDB;

CREATE TABLE `User` (
  Id               INT UNSIGNED NOT NULL AUTO_INCREMENT,
  RoleId           INT UNSIGNED NOT NULL,
  Nickname         VARCHAR(30)  NOT NULL,
  Email            VARCHAR(100) NOT NULL,
  PasswordHash     CHAR(60) CHARACTER SET ascii NOT NULL,
  RegistrationDate DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (Id),
  UNIQUE KEY uq_user_nickname (Nickname),
  UNIQUE KEY uq_user_email (Email),
  CONSTRAINT fk_user_role FOREIGN KEY (RoleId) REFERENCES `Role`(Id) ON DELETE RESTRICT,
  CONSTRAINT chk_user_nickname CHECK (CHAR_LENGTH(Nickname) >= 3),
  CONSTRAINT chk_user_email    CHECK (Email REGEXP '^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$')
) ENGINE=InnoDB;

CREATE TABLE `Comment` (
  Id         INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  UserId     INT UNSIGNED  NOT NULL,
  AircraftId INT UNSIGNED  NOT NULL,
  Text       VARCHAR(1000) NOT NULL,
  CreatedAt  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (Id),
  CONSTRAINT fk_comment_user     FOREIGN KEY (UserId)     REFERENCES `User`(Id)     ON DELETE CASCADE,
  CONSTRAINT fk_comment_aircraft FOREIGN KEY (AircraftId) REFERENCES `Aircraft`(Id) ON DELETE CASCADE,
  CONSTRAINT chk_comment_text CHECK (CHAR_LENGTH(TRIM(Text)) >= 1)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------- тестові дані
INSERT INTO `Language` (Code, Name) VALUES ('en','English'), ('uk','Українська'), ('de','Deutsch');

INSERT INTO `Country` (Name) VALUES ('USSR'), ('USA'), ('Ukraine'), ('United Kingdom');
INSERT INTO `CountryTranslation` VALUES
  (1,2,'СРСР'), (2,2,'США'), (3,2,'Україна'), (4,2,'Велика Британія'), (3,3,'Ukraine');

INSERT INTO `Category` (ParentId, Name) VALUES
  (NULL,'Aircraft'),          -- 1
  (1,'Military aircraft'),    -- 2
  (2,'Fighters'),             -- 3
  (2,'Bombers'),              -- 4
  (1,'Civil aircraft'),       -- 5
  (5,'Passenger aircraft'),   -- 6
  (5,'Cargo aircraft'),       -- 7
  (NULL,'Helicopters');       -- 8

INSERT INTO `Aircraft` (CategoryId, CountryId, InventoryNumber, Name, Description, ReleaseYear, ServiceStart, ServiceEnd) VALUES
  (3,1,'AM-0001','MiG-21','Supersonic jet fighter and interceptor.',1959,1959,NULL),
  (4,1,'AM-0002','Tu-22M3','Long-range supersonic strategic bomber.',1977,1983,NULL),
  (6,1,'AM-0003','Tu-104','One of the first jet airliners in the world.',1955,1956,1981),
  (7,3,'AM-0004','An-225 Mriya','The heaviest cargo aircraft ever built.',1988,1988,2022),
  (3,2,'AM-0005','F-86 Sabre','Transonic jet fighter of the Korean War.',1947,1949,1994),
  (8,1,'AM-0006','Mi-8','Medium twin-turbine transport helicopter.',1961,1967,NULL),
  (3,4,'AM-0007','Supermarine Spitfire','Single-seat fighter of the Second World War.',1936,1938,1961);

INSERT INTO `AircraftTranslation` VALUES
  (1,2,'МіГ-21','Надзвуковий реактивний винищувач-перехоплювач.'),
  (3,2,'Ту-104','Один з перших реактивних пасажирських літаків у світі.'),
  (4,2,'Ан-225 «Мрія»','Найважчий вантажний літак, який будь-коли був збудований.'),
  (4,3,'An-225 Mriya','Das schwerste jemals gebaute Frachtflugzeug.');

INSERT INTO `Designer` (CountryId, FullName) VALUES
  (1,'Artem Mikoyan'), (1,'Mikhail Gurevich'), (1,'Andrei Tupolev'),
  (3,'Oleg Antonov'), (3,'Petro Balabuiev'), (1,'Mikhail Mil'), (4,'Reginald Mitchell');
INSERT INTO `DesignerTranslation` VALUES
  (1,2,'Артем Мікоян'), (2,2,'Михайло Гуревич'), (3,2,'Андрій Туполєв'),
  (4,2,'Олег Антонов'), (5,2,'Петро Балабуєв'), (6,2,'Михайло Міль');
INSERT INTO `AircraftDesigner` VALUES (1,1),(1,2),(2,3),(3,3),(4,4),(4,5),(6,6),(7,7);

INSERT INTO `Photo` (AircraftId, FilePath, Caption, SortOrder) VALUES
  (1,'photos/aircraft/1/1.jpg','MiG-21 in the open-air exhibition',1),
  (1,'photos/aircraft/1/2.jpg','Cockpit',2),
  (4,'photos/aircraft/4/1.jpg','An-225 Mriya at Hostomel',1),
  (3,'photos/aircraft/3/1.jpg',NULL,1);

INSERT INTO `Role` (Name) VALUES ('visitor'), ('moderator'), ('administrator');
-- PasswordHash: умовні bcrypt-хеші (60 символів)
INSERT INTO `User` (RoleId, Nickname, Email, PasswordHash, RegistrationDate) VALUES
  (3,'admin','admin@aviamuseum.example', CONCAT('$2b$12$', REPEAT('a',53)), '2026-01-10 09:00:00'),
  (2,'moder_ivan','ivan@aviamuseum.example', CONCAT('$2b$12$', REPEAT('b',53)), '2026-01-12 10:00:00'),
  (1,'SkyFan','skyfan@mail.example', CONCAT('$2b$12$', REPEAT('c',53)), '2026-03-01 18:20:00'),
  (1,'Pilot_UA','pilot@mail.example', CONCAT('$2b$12$', REPEAT('d',53)), '2026-04-15 12:05:00'),
  (1,'jet_lover','jet@mail.example', CONCAT('$2b$12$', REPEAT('e',53)), '2026-05-20 21:40:00');

INSERT INTO `Comment` (UserId, AircraftId, Text, CreatedAt) VALUES
  (3,4,'Mriya is a legend!','2026-03-02 10:00:00'),
  (4,4,'Дуже шкода, що її знищили.','2026-04-16 11:00:00'),
  (5,4,'Saw it in 2019, huge!','2026-05-21 09:30:00'),
  (3,1,'Classic fighter.','2026-03-05 15:00:00'),
  (4,1,'Мій дід на ньому літав.','2026-04-20 08:15:00'),
  (5,7,'Beautiful elliptical wing.','2026-06-01 19:00:00'),
  (3,3,'First jet airliner I have seen.','2026-06-10 13:45:00');

-- ---------------------------------------------------------------- денормалізація
-- Лічильник коментарів (підтримуватиметься тригерами в ЛР5)
ALTER TABLE `Aircraft`
  ADD COLUMN CommentCount INT UNSIGNED NOT NULL DEFAULT 0;

UPDATE `Aircraft` AS a
SET a.CommentCount = (SELECT COUNT(*) FROM `Comment` AS cm WHERE cm.AircraftId = a.Id);

-- ------------------------------------------------- додаткові тестові дані
-- Коментарі за різні квартали 2026 року, щоб продемонструвати розподіл за секціями
INSERT INTO `Comment` (UserId, AircraftId, Text, CreatedAt) VALUES
  (5,2,'Impressive swing-wing design.','2026-01-20 17:10:00'),
  (4,6,'Мі-8 – справжній трудяга.','2026-07-14 12:30:00'),
  (3,5,'Great example of early jet fighters.','2026-08-03 16:00:00'),
  (5,4,'Чекаємо на відновлення «Мрії»!','2026-10-09 10:20:00'),
  (4,7,'Spitfire is my favourite.','2026-11-25 18:45:00');

UPDATE `Aircraft` AS a
SET a.CommentCount = (SELECT COUNT(*) FROM `Comment` AS cm WHERE cm.AircraftId = a.Id);

-- ================================================= 1. КЛАСТЕРИЗАЦІЯ (секціонування)
-- Секціонована копія таблиці Comment (ім'я малими літерами – вимога MySQL 8.0.17 під Windows): секції за кварталами 2026 року.
-- MySQL вимагає, щоб кожен унікальний ключ містив стовпець секціонування,
-- тому первинний ключ складений (Id, CreatedAt); зовнішні ключі в секціонованих
-- таблицях не підтримуються, тому робоча таблиця Comment залишається без змін.
DROP TABLE IF EXISTS `comment_pt`;
CREATE TABLE `comment_pt` (
  Id         INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  UserId     INT UNSIGNED  NOT NULL,
  AircraftId INT UNSIGNED  NOT NULL,
  Text       VARCHAR(1000) NOT NULL,
  CreatedAt  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (Id, CreatedAt),
  KEY idx_commentpt_aircraft (AircraftId),
  KEY idx_commentpt_user (UserId),
  CONSTRAINT chk_commentpt_text CHECK (CHAR_LENGTH(TRIM(Text)) >= 1)
) ENGINE=InnoDB
PARTITION BY RANGE COLUMNS (CreatedAt) (
  PARTITION p2026q1  VALUES LESS THAN ('2026-04-01'),
  PARTITION p2026q2  VALUES LESS THAN ('2026-07-01'),
  PARTITION p2026q3  VALUES LESS THAN ('2026-10-01'),
  PARTITION p2026q4  VALUES LESS THAN ('2027-01-01'),
  PARTITION p_future VALUES LESS THAN (MAXVALUE)
);

INSERT INTO `comment_pt` (Id, UserId, AircraftId, Text, CreatedAt)
SELECT Id, UserId, AircraftId, Text, CreatedAt FROM `Comment`;

-- ================================================= 2. ПРЕДСТАВЛЕННЯ
-- 2.1 Каталог експонатів усіма мовами з підстановкою англійського тексту,
--     якщо перекладу немає. Мова обирається умовою WHERE LanguageCode = '..'
CREATE OR REPLACE VIEW `v_aircraft_catalog` AS
SELECT l.Code                              AS LanguageCode,
       a.Id                                AS AircraftId,
       a.InventoryNumber,
       COALESCE(t.Name, a.Name)            AS Name,
       COALESCE(t.Description, a.Description) AS Description,
       c.Name                              AS CategoryName,
       COALESCE(ct.Name, co.Name)          AS CountryName,
       ds.Designers,
       a.ReleaseYear,
       a.ServiceStart,
       a.ServiceEnd,
       a.CommentCount,
       (t.AircraftId IS NOT NULL)          AS IsTranslated
FROM `Aircraft` AS a
CROSS JOIN `Language` AS l
JOIN `Category` AS c ON c.Id = a.CategoryId
JOIN `Country`  AS co ON co.Id = a.CountryId
LEFT JOIN `AircraftTranslation` AS t
       ON t.AircraftId = a.Id AND t.LanguageId = l.Id
LEFT JOIN `CountryTranslation` AS ct
       ON ct.CountryId = co.Id AND ct.LanguageId = l.Id
LEFT JOIN (SELECT ad.AircraftId,
                  dl.Id AS LanguageId,
                  GROUP_CONCAT(COALESCE(dt.FullName, d.FullName)
                               ORDER BY d.FullName SEPARATOR ', ') AS Designers
           FROM `AircraftDesigner` AS ad
           JOIN `Designer` AS d ON d.Id = ad.DesignerId
           CROSS JOIN `Language` AS dl
           LEFT JOIN `DesignerTranslation` AS dt
                  ON dt.DesignerId = d.Id AND dt.LanguageId = dl.Id
           GROUP BY ad.AircraftId, dl.Id) AS ds
       ON ds.AircraftId = a.Id AND ds.LanguageId = l.Id;

-- 2.2 Дерево категорій (динамічна ієрархія) з рівнем вкладеності та повним шляхом
CREATE OR REPLACE VIEW `v_category_tree` AS
WITH RECURSIVE tree (Id, ParentId, Name, Level, Path) AS (
  SELECT Id, ParentId, Name, 0, CAST(Name AS CHAR(1000))
  FROM `Category` WHERE ParentId IS NULL
  UNION ALL
  SELECT c.Id, c.ParentId, c.Name, t.Level + 1, CONCAT(t.Path, ' > ', c.Name)
  FROM `Category` AS c JOIN tree AS t ON c.ParentId = t.Id
)
SELECT Id, ParentId, Name, Level, Path FROM tree;

-- 2.3 Стрічка коментарів: псевдонім автора, назва експоната, текст, дата
CREATE OR REPLACE VIEW `v_comment_feed` AS
SELECT cm.Id        AS CommentId,
       cm.AircraftId,
       a.Name       AS AircraftName,
       cm.UserId,
       u.Nickname,
       cm.Text,
       cm.CreatedAt
FROM `Comment`  AS cm
JOIN `User`     AS u ON u.Id = cm.UserId
JOIN `Aircraft` AS a ON a.Id = cm.AircraftId;
-- ================================================= 3. ІНДЕКСИ

-- 3.1 Коментарі до експоната, впорядковані за датою
--     (також замінює автоматичний індекс зовнішнього ключа fk_comment_aircraft)
ALTER TABLE `Comment`
  ADD INDEX idx_comment_aircraft_date (AircraftId, CreatedAt) USING BTREE;

-- 3.2 Експонати за кількістю коментарів (запит №3 після денормалізації)
ALTER TABLE `Aircraft`
  ADD INDEX idx_aircraft_comments (CommentCount DESC, Name ASC) USING BTREE;

-- 3.3 Пошук і сортування експонатів за назвою
ALTER TABLE `Aircraft`
  ADD INDEX idx_aircraft_name (Name) USING BTREE;

-- 3.4 Відбір експонатів за роком випуску
ALTER TABLE `Aircraft`
  ADD INDEX idx_aircraft_release_year (ReleaseYear) USING BTREE;

-- ================================================= 4. ЖУРНАЛ ЗМІН ЕКСПОНАТІВ
-- Заповнюватиметься тригерами на таблиці Aircraft у ЛР5.
-- AircraftId без зовнішнього ключа: історія зберігається і після видалення експоната.
DROP TABLE IF EXISTS `AircraftLog`;
CREATE TABLE `AircraftLog` (
  Id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  AircraftId INT UNSIGNED NOT NULL,
  Action     ENUM('INSERT','UPDATE','DELETE') NOT NULL,
  ChangedAt  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  DbUser     VARCHAR(93)  NOT NULL,
  Details    VARCHAR(500) NULL,
  PRIMARY KEY (Id),
  KEY idx_aircraftlog_aircraft (AircraftId, ChangedAt)
) ENGINE=InnoDB;


-- ================================================= ЛР5: ТРИГЕРИ, ПРОЦЕДУРИ, ФУНКЦІЯ
USE aviation_museum;

-- Повторний запуск скрипта: спочатку видаляємо об'єкти ЛР5, якщо вони вже є
DROP TRIGGER IF EXISTS comment_AI;
DROP TRIGGER IF EXISTS comment_AD;
DROP TRIGGER IF EXISTS aircraft_BI;
DROP TRIGGER IF EXISTS aircraft_BU;
DROP TRIGGER IF EXISTS aircraft_AU;
DROP TRIGGER IF EXISTS aircraft_AD;
DROP FUNCTION  IF EXISTS fn_aircraft_name;
DROP PROCEDURE IF EXISTS sp_catalog;
DROP PROCEDURE IF EXISTS sp_aircraft_by_category;
DROP PROCEDURE IF EXISTS sp_add_aircraft;
DROP PROCEDURE IF EXISTS sp_delete_user;

DELIMITER $$

-- =====================================================================
-- 1. ТРИГЕРИ
-- =====================================================================

-- 1.1 Після додавання коментаря збільшує лічильник коментарів експоната
CREATE TRIGGER comment_AI
AFTER INSERT ON `Comment`
FOR EACH ROW
BEGIN
  UPDATE `Aircraft`
  SET CommentCount = CommentCount + 1
  WHERE Id = NEW.AircraftId;
END$$

-- 1.2 Після видалення коментаря зменшує лічильник коментарів експоната
CREATE TRIGGER comment_AD
AFTER DELETE ON `Comment`
FOR EACH ROW
BEGIN
  UPDATE `Aircraft`
  SET CommentCount = IF(CommentCount > 0, CommentCount - 1, 0)
  WHERE Id = OLD.AircraftId;
END$$

-- 1.3 Перед додаванням експоната: роки не можуть бути більшими за поточний,
--     лічильник коментарів нового експоната завжди 0
CREATE TRIGGER aircraft_BI
BEFORE INSERT ON `Aircraft`
FOR EACH ROW
BEGIN
  DECLARE cur_year SMALLINT UNSIGNED DEFAULT YEAR(CURDATE());
  DECLARE msg VARCHAR(128);
  IF NEW.ReleaseYear > cur_year
     OR NEW.ServiceStart > cur_year
     OR NEW.ServiceEnd > cur_year THEN
    SET msg = CONCAT('Рік випуску та роки експлуатації не можуть бути більшими за ', cur_year);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
  END IF;
  SET NEW.CommentCount = 0;
END$$

-- 1.4 Перед зміною експоната: та сама перевірка років
CREATE TRIGGER aircraft_BU
BEFORE UPDATE ON `Aircraft`
FOR EACH ROW
BEGIN
  DECLARE cur_year SMALLINT UNSIGNED DEFAULT YEAR(CURDATE());
  DECLARE msg VARCHAR(128);
  IF NEW.ReleaseYear > cur_year
     OR NEW.ServiceStart > cur_year
     OR NEW.ServiceEnd > cur_year THEN
    SET msg = CONCAT('Рік випуску та роки експлуатації не можуть бути більшими за ', cur_year);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
  END IF;
END$$

-- 1.5 Після зміни експоната записує в журнал AircraftLog змінені поля
--     у вигляді «Поле: старе -> нове». Зміна лише CommentCount (її роблять
--     тригери коментарів) у журнал не потрапляє.
CREATE TRIGGER aircraft_AU
AFTER UPDATE ON `Aircraft`
FOR EACH ROW
BEGIN
  DECLARE details VARCHAR(2000);
  SET details = CONCAT_WS('; ',
    IF(OLD.InventoryNumber <=> NEW.InventoryNumber, NULL,
       CONCAT('InventoryNumber: ', OLD.InventoryNumber, ' -> ', NEW.InventoryNumber)),
    IF(OLD.Name <=> NEW.Name, NULL,
       CONCAT('Name: ', OLD.Name, ' -> ', NEW.Name)),
    IF(OLD.Description <=> NEW.Description, NULL, 'Description changed'),
    IF(OLD.CategoryId <=> NEW.CategoryId, NULL,
       CONCAT('CategoryId: ', OLD.CategoryId, ' -> ', NEW.CategoryId)),
    IF(OLD.CountryId <=> NEW.CountryId, NULL,
       CONCAT('CountryId: ', OLD.CountryId, ' -> ', NEW.CountryId)),
    IF(OLD.ReleaseYear <=> NEW.ReleaseYear, NULL,
       CONCAT('ReleaseYear: ', OLD.ReleaseYear, ' -> ', NEW.ReleaseYear)),
    IF(OLD.ServiceStart <=> NEW.ServiceStart, NULL,
       CONCAT('ServiceStart: ', OLD.ServiceStart, ' -> ', NEW.ServiceStart)),
    IF(OLD.ServiceEnd <=> NEW.ServiceEnd, NULL,
       CONCAT('ServiceEnd: ', IFNULL(OLD.ServiceEnd, 'NULL'), ' -> ', IFNULL(NEW.ServiceEnd, 'NULL'))));
  IF details <> '' THEN
    INSERT INTO `AircraftLog` (AircraftId, Action, DbUser, Details)
    VALUES (NEW.Id, 'UPDATE', LEFT(USER(), 93), LEFT(details, 500));
  END IF;
END$$

-- 1.6 Після видалення експоната записує в журнал, що саме було видалено
CREATE TRIGGER aircraft_AD
AFTER DELETE ON `Aircraft`
FOR EACH ROW
BEGIN
  INSERT INTO `AircraftLog` (AircraftId, Action, DbUser, Details)
  VALUES (OLD.Id, 'DELETE', LEFT(USER(), 93),
          LEFT(CONCAT('InventoryNumber: ', OLD.InventoryNumber,
                      '; Name: ', OLD.Name,
                      '; ReleaseYear: ', OLD.ReleaseYear,
                      '; Comments: ', OLD.CommentCount), 500));
END$$

-- =====================================================================
-- 2. ФУНКЦІЯ
-- =====================================================================

-- 2.1 Назва експоната заданою мовою; якщо перекладу немає — англійська назва
CREATE FUNCTION fn_aircraft_name(p_aircraft_id INT UNSIGNED, p_lang CHAR(2))
RETURNS VARCHAR(100)
READS SQL DATA
BEGIN
  DECLARE v_name VARCHAR(100) DEFAULT NULL;
  SELECT COALESCE(t.Name, a.Name) INTO v_name
  FROM `Aircraft` AS a
  LEFT JOIN `Language` AS l ON l.Code = p_lang
  LEFT JOIN `AircraftTranslation` AS t
         ON t.AircraftId = a.Id AND t.LanguageId = l.Id
  WHERE a.Id = p_aircraft_id;
  RETURN v_name;
END$$

-- =====================================================================
-- 3. ЗБЕРЕЖЕНІ ПРОЦЕДУРИ
-- =====================================================================

-- 3.1 Каталог експонатів заданою мовою (запит №1 з ЛР3).
--     Невідомий код мови замінюється на англійську.
CREATE PROCEDURE sp_catalog(IN p_lang CHAR(2))
READS SQL DATA
BEGIN
  IF NOT EXISTS (SELECT 1 FROM `Language` WHERE Code = p_lang) THEN
    SET p_lang = 'en';
  END IF;
  SELECT AircraftId, InventoryNumber, Name, CategoryName, CountryName,
         Designers, ReleaseYear, ServiceStart, ServiceEnd, CommentCount
  FROM `v_aircraft_catalog`
  WHERE LanguageCode = p_lang
  ORDER BY Name;
END$$

-- 3.2 Експонати категорії разом з усіма її підкатегоріями
--     (запит №2 з ЛР3, рекурсивний обхід динамічної ієрархії Category)
CREATE PROCEDURE sp_aircraft_by_category(IN p_category_id INT UNSIGNED)
READS SQL DATA
BEGIN
  IF NOT EXISTS (SELECT 1 FROM `Category` WHERE Id = p_category_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Категорію не знайдено';
  END IF;
  WITH RECURSIVE sub (Id) AS (
    SELECT Id FROM `Category` WHERE Id = p_category_id
    UNION ALL
    SELECT c.Id FROM `Category` AS c JOIN sub AS s ON c.ParentId = s.Id
  )
  SELECT a.Id, a.InventoryNumber, a.Name, ct.Path AS Category, a.ReleaseYear
  FROM `Aircraft` AS a
  JOIN sub ON sub.Id = a.CategoryId
  JOIN `v_category_tree` AS ct ON ct.Id = a.CategoryId
  ORDER BY ct.Path, a.Name;
END$$

-- 3.3 Додавання експоната разом з українським перекладом в одній транзакції.
--     Якщо будь-яка операція не вдалася, усе відкочується.
--     Процедура сама записує подію INSERT у журнал AircraftLog.
CREATE PROCEDURE sp_add_aircraft(
  IN  p_category_id    INT UNSIGNED,
  IN  p_country_id     INT UNSIGNED,
  IN  p_inventory      VARCHAR(20),
  IN  p_name           VARCHAR(100),
  IN  p_description    TEXT,
  IN  p_release_year   SMALLINT UNSIGNED,
  IN  p_service_start  SMALLINT UNSIGNED,
  IN  p_service_end    SMALLINT UNSIGNED,
  IN  p_name_uk        VARCHAR(100),
  IN  p_description_uk TEXT,
  OUT p_aircraft_id    INT UNSIGNED)
MODIFIES SQL DATA
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_aircraft_id = NULL;
    RESIGNAL;
  END;

  START TRANSACTION;

  INSERT INTO `Aircraft` (CategoryId, CountryId, InventoryNumber, Name, Description,
                          ReleaseYear, ServiceStart, ServiceEnd)
  VALUES (p_category_id, p_country_id, p_inventory, p_name, p_description,
          p_release_year, p_service_start, p_service_end);
  SET p_aircraft_id = LAST_INSERT_ID();

  IF p_name_uk IS NOT NULL THEN
    INSERT INTO `AircraftTranslation` (AircraftId, LanguageId, Name, Description)
    SELECT p_aircraft_id, Id, p_name_uk, COALESCE(p_description_uk, p_description)
    FROM `Language` WHERE Code = 'uk';
  END IF;

  INSERT INTO `AircraftLog` (AircraftId, Action, DbUser, Details)
  VALUES (p_aircraft_id, 'INSERT', LEFT(USER(), 93),
          LEFT(CONCAT('InventoryNumber: ', p_inventory, '; Name: ', p_name,
                      '; ReleaseYear: ', p_release_year,
                      '; uk translation: ', IF(p_name_uk IS NULL, 'no', 'yes')), 500));

  COMMIT;
END$$

-- 3.4 Видалення відвідувача адміністратором разом з усіма його коментарями.
--     Коментарі видаляються явно, щоб спрацював тригер comment_AD
--     (каскадне видалення за зовнішнім ключем тригери не запускає).
--     Останнього адміністратора видалити не можна.
CREATE PROCEDURE sp_delete_user(
  IN  p_user_id          INT UNSIGNED,
  OUT p_deleted_comments INT UNSIGNED)
MODIFIES SQL DATA
BEGIN
  DECLARE v_role VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SELECT r.Name INTO v_role
  FROM `User` AS u JOIN `Role` AS r ON r.Id = u.RoleId
  WHERE u.Id = p_user_id;

  IF v_role IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Користувача не знайдено';
  END IF;

  IF v_role = 'administrator' AND
     (SELECT COUNT(*) FROM `User` AS u JOIN `Role` AS r ON r.Id = u.RoleId
      WHERE r.Name = 'administrator') = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Не можна видалити останнього адміністратора';
  END IF;

  START TRANSACTION;
  DELETE FROM `Comment` WHERE UserId = p_user_id;
  SET p_deleted_comments = ROW_COUNT();
  DELETE FROM `User` WHERE Id = p_user_id;
  COMMIT;
END$$

DELIMITER ;


-- ================================================= ЛР6: БЕЗПЕКА БАЗИ ДАНИХ
USE aviation_museum;

DROP EVENT     IF EXISTS ev_daily_backup;
DROP PROCEDURE IF EXISTS sp_encrypt_emails;
DROP PROCEDURE IF EXISTS sp_decrypt_emails;
DROP PROCEDURE IF EXISTS sp_backup_data;
DROP PROCEDURE IF EXISTS sp_restore_data;

-- =====================================================================
-- 1. ШИФРУВАННЯ ЕЛЕКТРОННИХ АДРЕС КОРИСТУВАЧІВ
-- =====================================================================

-- 1.1 Зашифрована адреса довша за відкриту: 100 символів -> до 224 символів HEX,
--     у відкритому вигляді стовпець, як і раніше, приймає лише правильну адресу
ALTER TABLE `User` DROP CHECK chk_user_email;
ALTER TABLE `User` MODIFY Email VARCHAR(255) NOT NULL;
ALTER TABLE `User` ADD CONSTRAINT chk_user_email CHECK (
  (CHAR_LENGTH(Email) <= 100 AND Email REGEXP '^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$')
  OR Email REGEXP '^([0-9A-F]{32})+$');

DELIMITER $$

-- 1.2 Шифрує всі ще не зашифровані адреси (у шифротексті HEX немає символу @)
CREATE PROCEDURE sp_encrypt_emails(IN p_key VARCHAR(64))
MODIFIES SQL DATA
BEGIN
  IF p_key IS NULL OR CHAR_LENGTH(p_key) < 8 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ключ має містити щонайменше 8 символів';
  END IF;
  UPDATE `User`
  SET Email = HEX(AES_ENCRYPT(Email, SHA2(p_key, 256)))
  WHERE Email LIKE '%@%';
  SELECT ROW_COUNT() AS EncryptedRows;
END$$

-- 1.3 Дешифрує всі зашифровані адреси. Якщо ключ неправильний, дані не змінюються
CREATE PROCEDURE sp_decrypt_emails(IN p_key VARCHAR(64))
MODIFIES SQL DATA
BEGIN
  IF EXISTS (SELECT 1 FROM `User`
             WHERE Email NOT LIKE '%@%'
               AND IFNULL(LOCATE('@', AES_DECRYPT(UNHEX(Email), SHA2(p_key, 256))), 0) = 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Неправильний ключ шифрування';
  END IF;
  UPDATE `User`
  SET Email = CONVERT(AES_DECRYPT(UNHEX(Email), SHA2(p_key, 256)) USING utf8mb4)
  WHERE Email NOT LIKE '%@%';
  SELECT ROW_COUNT() AS DecryptedRows;
END$$

DELIMITER ;

-- =====================================================================
-- 2. РЕЗЕРВНЕ КОПІЮВАННЯ
-- =====================================================================

-- 2.1 Окрема база даних для копії. CREATE TABLE ... LIKE не переносить зовнішні ключі та тригери.
--     Повторний запуск скрипта не видаляє вже збережену копію
CREATE DATABASE IF NOT EXISTS aviation_museum_backup
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Language` LIKE aviation_museum.`Language`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Country` LIKE aviation_museum.`Country`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`CountryTranslation` LIKE aviation_museum.`CountryTranslation`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Category` LIKE aviation_museum.`Category`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Aircraft` LIKE aviation_museum.`Aircraft`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`AircraftTranslation` LIKE aviation_museum.`AircraftTranslation`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Designer` LIKE aviation_museum.`Designer`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`DesignerTranslation` LIKE aviation_museum.`DesignerTranslation`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`AircraftDesigner` LIKE aviation_museum.`AircraftDesigner`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Photo` LIKE aviation_museum.`Photo`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Role` LIKE aviation_museum.`Role`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`User` LIKE aviation_museum.`User`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`Comment` LIKE aviation_museum.`Comment`;
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`AircraftLog` LIKE aviation_museum.`AircraftLog`;

-- 2.2 Журнал копіювань і відновлень
CREATE TABLE IF NOT EXISTS aviation_museum_backup.`BackupLog` (
  Id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  Action    ENUM('BACKUP','RESTORE') NOT NULL,
  CreatedAt DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  RowsCount INT UNSIGNED NOT NULL,
  PRIMARY KEY (Id)
) ENGINE=InnoDB;

DELIMITER $$

-- 2.3 Збереження: замінює попередню копію поточними даними в одній транзакції
CREATE PROCEDURE sp_backup_data()
MODIFIES SQL DATA
BEGIN
  DECLARE v_tables VARCHAR(500) DEFAULT
    'Language,Country,CountryTranslation,Category,Aircraft,'
    'AircraftTranslation,Designer,DesignerTranslation,'
    'AircraftDesigner,Photo,Role,User,Comment,AircraftLog';
  DECLARE v_table VARCHAR(64);
  DECLARE v_rows  INT UNSIGNED DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  WHILE v_tables <> '' DO
    SET v_table  = SUBSTRING_INDEX(v_tables, ',', 1);
    SET v_tables = SUBSTRING(v_tables, CHAR_LENGTH(v_table) + 2);

    SET @sql_text = CONCAT('DELETE FROM aviation_museum_backup.`', v_table, '`');
    PREPARE stmt FROM @sql_text;
    EXECUTE stmt;

    SET @sql_text = CONCAT('INSERT INTO aviation_museum_backup.`', v_table,
                           '` SELECT * FROM aviation_museum.`', v_table, '`');
    PREPARE stmt FROM @sql_text;
    EXECUTE stmt;
    SET v_rows = v_rows + ROW_COUNT();
    DEALLOCATE PREPARE stmt;
  END WHILE;
  INSERT INTO aviation_museum_backup.`BackupLog` (Action, RowsCount) VALUES ('BACKUP', v_rows);
  COMMIT;
END$$

-- 2.4 Відтворення: повертає дані всіх таблиць до стану останньої копії.
--     Comment відновлюється після Aircraft, тому тригер comment_AI сам відновлює CommentCount;
--     AircraftLog відновлюється останнім, щоб прибрати записи тригерів про саме відновлення.
CREATE PROCEDURE sp_restore_data()
MODIFIES SQL DATA
BEGIN
  DECLARE v_tables VARCHAR(500) DEFAULT
    'Language,Country,CountryTranslation,Category,Aircraft,'
    'AircraftTranslation,Designer,DesignerTranslation,'
    'AircraftDesigner,Photo,Role,User,Comment,AircraftLog';
  DECLARE v_table VARCHAR(64);
  DECLARE v_rows  INT UNSIGNED DEFAULT 0;
  DECLARE v_fk    INT DEFAULT @@SESSION.foreign_key_checks;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET SESSION foreign_key_checks = v_fk;
    RESIGNAL;
  END;

  IF NOT EXISTS (SELECT 1 FROM aviation_museum_backup.`BackupLog`
                 WHERE Action = 'BACKUP')
     OR NOT EXISTS (SELECT 1 FROM aviation_museum_backup.`Language`) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Резервної копії ще немає';
  END IF;

  SET SESSION foreign_key_checks = 0;
  START TRANSACTION;
  DELETE FROM aviation_museum.`Comment`;
  WHILE v_tables <> '' DO
    SET v_table  = SUBSTRING_INDEX(v_tables, ',', 1);
    SET v_tables = SUBSTRING(v_tables, CHAR_LENGTH(v_table) + 2);

    SET @sql_text = CONCAT('DELETE FROM aviation_museum.`', v_table, '`');
    PREPARE stmt FROM @sql_text;
    EXECUTE stmt;

    SET @sql_text = CONCAT('INSERT INTO aviation_museum.`', v_table,
                           '` SELECT * FROM aviation_museum_backup.`', v_table, '`');
    PREPARE stmt FROM @sql_text;
    EXECUTE stmt;
    SET v_rows = v_rows + ROW_COUNT();
    DEALLOCATE PREPARE stmt;
  END WHILE;
  INSERT INTO aviation_museum_backup.`BackupLog` (Action, RowsCount) VALUES ('RESTORE', v_rows);
  COMMIT;
  SET SESSION foreign_key_checks = v_fk;
END$$

DELIMITER ;

-- 2.5 Щоденний автоматичний запуск о 20:00
SET GLOBAL event_scheduler = ON;
CREATE EVENT ev_daily_backup
  ON SCHEDULE EVERY 1 DAY
  STARTS CURRENT_DATE + INTERVAL 20 HOUR
  ON COMPLETION PRESERVE
  COMMENT 'Щодобове резервне копіювання aviation_museum'
  DO CALL aviation_museum.sp_backup_data();

-- =====================================================================
-- 3. РОЛІ ТА КОРИСТУВАЧІ MySQL
-- =====================================================================
DROP USER IF EXISTS 'museum_admin'@'localhost', 'museum_guest'@'localhost',
                    'museum_visitor'@'localhost', 'museum_moderator'@'localhost';
DROP ROLE IF EXISTS 'role_admin', 'role_guest', 'role_visitor', 'role_moderator';
CREATE ROLE 'role_admin', 'role_guest', 'role_visitor', 'role_moderator';

-- 3.1 Адміністратор БД: усі права на робочу базу та базу резервних копій
GRANT ALL PRIVILEGES ON aviation_museum.*        TO 'role_admin';
GRANT ALL PRIVILEGES ON aviation_museum_backup.* TO 'role_admin';

-- 3.2 Гість: лише читання. Таблиці User, Role та AircraftLog недоступні
GRANT SELECT ON aviation_museum.`Language`            TO 'role_guest';
GRANT SELECT ON aviation_museum.`Country`             TO 'role_guest';
GRANT SELECT ON aviation_museum.`CountryTranslation`  TO 'role_guest';
GRANT SELECT ON aviation_museum.`Category`            TO 'role_guest';
GRANT SELECT ON aviation_museum.`Aircraft`            TO 'role_guest';
GRANT SELECT ON aviation_museum.`AircraftTranslation` TO 'role_guest';
GRANT SELECT ON aviation_museum.`Designer`            TO 'role_guest';
GRANT SELECT ON aviation_museum.`DesignerTranslation` TO 'role_guest';
GRANT SELECT ON aviation_museum.`AircraftDesigner`    TO 'role_guest';
GRANT SELECT ON aviation_museum.`Photo`               TO 'role_guest';
GRANT SELECT ON aviation_museum.`Comment`             TO 'role_guest';
GRANT SELECT ON aviation_museum.`v_aircraft_catalog`  TO 'role_guest';
GRANT SELECT ON aviation_museum.`v_category_tree`     TO 'role_guest';
GRANT SELECT ON aviation_museum.`v_comment_feed`      TO 'role_guest';
GRANT EXECUTE ON PROCEDURE aviation_museum.sp_catalog              TO 'role_guest';
GRANT EXECUTE ON PROCEDURE aviation_museum.sp_aircraft_by_category TO 'role_guest';
GRANT EXECUTE ON FUNCTION  aviation_museum.fn_aircraft_name        TO 'role_guest';

-- 3.3 Відвідувач: лише внесення. Стовпець RoleId не дозволено, тому новий
--     користувач завжди отримує роль visitor (1) зі значення за замовчуванням
ALTER TABLE `User` ALTER COLUMN RoleId SET DEFAULT 1;
GRANT INSERT (Nickname, Email, PasswordHash) ON aviation_museum.`User`    TO 'role_visitor';
GRANT INSERT (UserId, AircraftId, Text)      ON aviation_museum.`Comment` TO 'role_visitor';

-- 3.4 Модератор: усе, що може гість, а також запис даних про експонати та видалення коментарів
GRANT 'role_guest' TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`Country`             TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`CountryTranslation`  TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`Category`            TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`Aircraft`            TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`AircraftTranslation` TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`Designer`            TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`DesignerTranslation` TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`AircraftDesigner`    TO 'role_moderator';
GRANT INSERT, UPDATE, DELETE ON aviation_museum.`Photo`               TO 'role_moderator';
GRANT DELETE                 ON aviation_museum.`Comment`             TO 'role_moderator';
GRANT EXECUTE ON PROCEDURE aviation_museum.sp_add_aircraft TO 'role_moderator';

-- 3.5 Облікові записи (навчальні паролі). mysql_native_password підтримує phpMyAdmin 4.9
CREATE USER 'museum_admin'@'localhost'     IDENTIFIED WITH mysql_native_password BY 'Admin_2026!';
CREATE USER 'museum_guest'@'localhost'     IDENTIFIED WITH mysql_native_password BY 'Guest_2026!';
CREATE USER 'museum_visitor'@'localhost'   IDENTIFIED WITH mysql_native_password BY 'Visitor_2026!';
CREATE USER 'museum_moderator'@'localhost' IDENTIFIED WITH mysql_native_password BY 'Moder_2026!';

GRANT 'role_admin'     TO 'museum_admin'@'localhost';
GRANT 'role_guest'     TO 'museum_guest'@'localhost';
GRANT 'role_visitor'   TO 'museum_visitor'@'localhost';
GRANT 'role_moderator' TO 'museum_moderator'@'localhost';
-- Роль вмикається автоматично під час входу
SET DEFAULT ROLE ALL TO 'museum_admin'@'localhost', 'museum_guest'@'localhost',
                        'museum_visitor'@'localhost', 'museum_moderator'@'localhost';


-- ================================================= ЛР7: ПІДГОТОВКА ДО ВЕБІНТЕРФЕЙСУ
USE aviation_museum;

-- 1. Обліковий запис для перевірки входу на сайт.
--    Читає лише стовпці, потрібні для аутентифікації; Email недоступний
DROP USER IF EXISTS 'museum_auth'@'localhost';
CREATE USER 'museum_auth'@'localhost' IDENTIFIED WITH mysql_native_password BY 'Auth_2026!';
GRANT SELECT (Id, RoleId, Nickname, PasswordHash) ON aviation_museum.`User` TO 'museum_auth'@'localhost';
GRANT SELECT ON aviation_museum.`Role` TO 'museum_auth'@'localhost';

-- 2. Справжні bcrypt-хеші замість умовних, щоб тестові користувачі могли увійти
--    admin: Admin#2026; moder_ivan: Moder#2026; SkyFan, Pilot_UA, jet_lover: Visitor#2026
UPDATE `User` SET PasswordHash = '$2b$12$KJIoOThuDS9QU8W020OuBulxsxrq291MXfOylKVw/4QyCBnsm2Wjy'
WHERE Nickname = 'admin';
UPDATE `User` SET PasswordHash = '$2b$12$87YV3P7EBRjHNtjq4Gtg/Ob6jkprH9UeUVSiCO6AYJx0rtMsi/uJS'
WHERE Nickname = 'moder_ivan';
UPDATE `User` SET PasswordHash = '$2b$12$nf2ABxNmmxS8rG7qqmST9.jq3g0nNXnMRO0Lt2lzKZSNJOm2SpZNu'
WHERE Nickname IN ('SkyFan', 'Pilot_UA', 'jet_lover');
