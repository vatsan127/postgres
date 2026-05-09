-- Sample database: a small social network.
-- Drop in dependency order so reruns are clean.

DROP TABLE IF EXISTS comments CASCADE;
DROP TABLE IF EXISTS likes CASCADE;
DROP TABLE IF EXISTS follows CASCADE;
DROP TABLE IF EXISTS posts CASCADE;
DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE users (
    id          SERIAL PRIMARY KEY,
    username    VARCHAR(40) NOT NULL UNIQUE,
    email       VARCHAR(120) NOT NULL UNIQUE,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE TABLE posts (
    id          SERIAL PRIMARY KEY,
    user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content     VARCHAR(280) NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Many-to-many: users follow users.
-- Composite PK prevents duplicate follow rows.
-- CHECK prevents a user following themselves.
CREATE TABLE follows (
    follower_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    followee_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW(),
    PRIMARY KEY (follower_id, followee_id),
    CHECK (follower_id <> followee_id)
);

-- Many-to-many: users like posts.
CREATE TABLE likes (
    user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    post_id     INTEGER NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, post_id)
);

CREATE TABLE comments (
    id          SERIAL PRIMARY KEY,
    user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    post_id     INTEGER NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    body        VARCHAR(240) NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Helpful secondary indexes.
-- Foreign-key columns aren't auto-indexed in Postgres; if you'll query by them, index them.
CREATE INDEX idx_posts_user_id     ON posts(user_id);
CREATE INDEX idx_comments_post_id  ON comments(post_id);
CREATE INDEX idx_comments_user_id  ON comments(user_id);
CREATE INDEX idx_follows_followee  ON follows(followee_id);
