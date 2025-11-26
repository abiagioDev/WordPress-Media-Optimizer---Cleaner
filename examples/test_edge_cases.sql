-- Test casi limite per verificare il regex corretto

-- File che NON devono essere modificati (nomi legittimi con numeri)
INSERT INTO wp_posts VALUES (1, 'Waiting-for-Godot_Ben-Whishaw-Tom-Edden-and-Lucian-Msamati-_Photo-Marc-Brenner-1.webp', 'Valid Name');
INSERT INTO wp_posts VALUES (2, 'photo-1.jpg', 'Valid Name');
INSERT INTO wp_posts VALUES (3, 'image-2.png', 'Valid Name');
INSERT INTO wp_posts VALUES (4, 'document-3.pdf', 'Valid Name');
INSERT INTO wp_posts VALUES (5, 'file-v2.jpg', 'Valid Name');
INSERT INTO wp_posts VALUES (6, 'logo-final-1.webp', 'Valid Name');
INSERT INTO wp_posts VALUES (7, 'header-revised-2.jpg', 'Valid Name');

-- File che DEVONO essere modificati (thumbnails WordPress)
INSERT INTO wp_posts VALUES (10, 'photo-150x150.jpg', 'Thumbnail');
INSERT INTO wp_posts VALUES (11, 'image-300x200.png', 'Thumbnail');
INSERT INTO wp_posts VALUES (12, 'banner-1920x1080.jpg', 'Thumbnail');
INSERT INTO wp_posts VALUES (13, 'thumb-768x432.webp', 'Thumbnail');
INSERT INTO wp_posts VALUES (14, 'gallery-2048x1536.jpeg', 'Thumbnail');
INSERT INTO wp_posts VALUES (15, 'document-scaled.pdf', 'Scaled');
INSERT INTO wp_posts VALUES (16, 'image-scaled.jpg', 'Scaled');

-- Casi misti
INSERT INTO wp_posts VALUES (20, 'photo-1-300x200.jpg', 'Has both -1 and dimensions');
INSERT INTO wp_posts VALUES (21, 'image-v2-scaled.jpg', 'Has -v2 and -scaled');
