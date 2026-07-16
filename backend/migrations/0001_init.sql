-- Migration number: 0001 	 2026-07-15T09:28:28.217Z

CREATE TABLE users (
  id TEXT PRIMARY KEY,
  apple_sub TEXT UNIQUE NOT NULL,
  display_name TEXT NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE TABLE drive_submissions (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id),
  drive_id TEXT UNIQUE NOT NULL,
  distance_meters REAL NOT NULL,
  driven_at INTEGER NOT NULL,
  submitted_at INTEGER NOT NULL
);

CREATE INDEX idx_drive_submissions_user ON drive_submissions(user_id);
