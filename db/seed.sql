-- Seed data for the social-network sample.
-- Idempotent against a fresh schema. Run after schema.sql.

INSERT INTO users (username, email) VALUES
    ('Reyna.Marvin',         'reyna@example.com'),
    ('Micah.Cremin',         'micah@example.com'),
    ('Alfredo66',            'alfredo@example.com'),
    ('Gerard_Mitchell42',    'gerard@example.com'),
    ('Frederique_Donnelly',  'fred@example.com'),
    ('Iva_Lindgren',         'iva@example.com'),
    ('Ignatius_Johns',       'ignatius@example.com'),
    ('Jannie_Boehm',         'jannie@example.com');

INSERT INTO posts (user_id, content) VALUES
    (1, 'First post from Reyna.'),
    (1, 'Coffee weather.'),
    (2, 'Hello world.'),
    (3, 'Long walk today.'),
    (3, 'Bought a new keyboard.'),
    (4, 'Working on a side project.'),
    (5, 'Anyone else watching the match?'),
    (6, 'Recipe ideas welcome.'),
    (7, 'Migration completed.'),
    (8, 'Reading about indexes.');

INSERT INTO follows (follower_id, followee_id) VALUES
    (1, 2), (1, 3), (1, 4),
    (2, 1), (2, 5),
    (3, 1), (3, 2),
    (4, 1), (4, 6), (4, 7),
    (5, 1), (5, 8),
    (6, 1),
    (7, 1), (7, 2), (7, 3),
    (8, 1);

INSERT INTO likes (user_id, post_id) VALUES
    (2, 1), (3, 1), (4, 1),
    (1, 3), (3, 3),
    (1, 4), (2, 4), (5, 4),
    (1, 7), (2, 7), (3, 7), (4, 7),
    (1, 10), (2, 10);

INSERT INTO comments (user_id, post_id, body) VALUES
    (2, 1, 'Welcome!'),
    (3, 1, 'Nice.'),
    (1, 3, 'Hi Micah.'),
    (4, 7, 'I am — exciting match.'),
    (5, 7, 'Score?'),
    (1, 10, 'Same here, just read about heap files.'),
    (2, 10, 'B-trees are neat.');
