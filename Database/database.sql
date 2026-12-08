CREATE DATABASE todo_app;
USE todo_app;

CREATE TABLE taches (
    id INT AUTO_INCREMENT PRIMARY KEY,
    titre VARCHAR(255) NOT NULL,
    description TEXT,
    terminee BOOLEAN DEFAULT FALSE,
    date_creation TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Version 2
CREATE TABLE categories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL
);

ALTER TABLE taches ADD COLUMN categorie_id INT,
ADD FOREIGN KEY (categorie_id) REFERENCES categories(id);