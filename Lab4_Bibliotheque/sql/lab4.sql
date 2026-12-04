CREATE DATABASE IF NOT EXISTS bibliotheque_lab4
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE bibliotheque_lab4;

SET FOREIGN_KEY_CHECKS = 0;
DROP PROCEDURE IF EXISTS emprunter_ouvrage;
DROP PROCEDURE IF EXISTS retourner_ouvrage;
DROP TABLE IF EXISTS emprunt;
DROP TABLE IF EXISTS ouvrage;
DROP TABLE IF EXISTS abonne;
DROP TABLE IF EXISTS auteur;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE auteur (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(120) NOT NULL
);

CREATE TABLE abonne (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(120) NOT NULL,
    email VARCHAR(180) NOT NULL UNIQUE
);

CREATE TABLE ouvrage (
    id INT AUTO_INCREMENT PRIMARY KEY,
    titre VARCHAR(180) NOT NULL,
    disponible BOOLEAN NOT NULL DEFAULT TRUE,
    auteur_id INT NOT NULL,
    CONSTRAINT fk_ouvrage_auteur
        FOREIGN KEY (auteur_id) REFERENCES auteur(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    INDEX idx_ouvrage_titre (titre),
    INDEX idx_ouvrage_disponible (disponible)
);

CREATE TABLE emprunt (
    id INT AUTO_INCREMENT PRIMARY KEY,
    ouvrage_id INT NOT NULL,
    abonne_id INT NOT NULL,
    date_emprunt DATE NOT NULL,
    date_retour_prevue DATE NOT NULL,
    date_retour DATE DEFAULT NULL,
    CONSTRAINT fk_emprunt_ouvrage
        FOREIGN KEY (ouvrage_id) REFERENCES ouvrage(id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_emprunt_abonne
        FOREIGN KEY (abonne_id) REFERENCES abonne(id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    INDEX idx_emprunt_abonne_retour (abonne_id, date_retour)
);

INSERT INTO auteur (id, nom) VALUES
(1, 'Victor Hugo'),
(2, 'Moliere'),
(3, 'Albert Camus');

INSERT INTO abonne (id, nom, email) VALUES
(1, 'Ahmed', 'ahmed@example.com'),
(2, 'Sara', 'sara@example.com'),
(3, 'Youssef', 'youssef@example.com');

INSERT INTO ouvrage (id, titre, disponible, auteur_id) VALUES
(1, 'Les Miserables', TRUE, 1),
(2, 'L Avare', TRUE, 2),
(3, 'L Etranger', FALSE, 3),
(4, 'Notre-Dame de Paris', TRUE, 1),
(5, 'Le Dernier Jour d un Condamne', TRUE, 1);

INSERT INTO emprunt (id, ouvrage_id, abonne_id, date_emprunt, date_retour_prevue, date_retour) VALUES
(1, 3, 1, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 14 DAY), NULL);

DELIMITER $$

CREATE PROCEDURE emprunter_ouvrage(
    IN p_ouvrage_id INT,
    IN p_abonne_id INT
)
BEGIN
    DECLARE v_disponible BOOLEAN DEFAULT FALSE;
    DECLARE v_nombre_emprunts INT DEFAULT 0;
    DECLARE v_existe INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_existe
    FROM ouvrage
    WHERE id = p_ouvrage_id;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ouvrage introuvable';
    END IF;

    SELECT disponible INTO v_disponible
    FROM ouvrage
    WHERE id = p_ouvrage_id
    FOR UPDATE;

    IF v_disponible = FALSE THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ouvrage non disponible';
    END IF;

    SELECT COUNT(*) INTO v_nombre_emprunts
    FROM emprunt
    WHERE abonne_id = p_abonne_id
      AND date_retour IS NULL;

    IF v_nombre_emprunts >= 3 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Limite de 3 emprunts atteinte';
    END IF;

    INSERT INTO emprunt (
        ouvrage_id,
        abonne_id,
        date_emprunt,
        date_retour_prevue
    ) VALUES (
        p_ouvrage_id,
        p_abonne_id,
        CURDATE(),
        DATE_ADD(CURDATE(), INTERVAL 14 DAY)
    );

    UPDATE ouvrage
    SET disponible = FALSE
    WHERE id = p_ouvrage_id;

    COMMIT;
END$$

CREATE PROCEDURE retourner_ouvrage(
    IN p_emprunt_id INT
)
BEGIN
    DECLARE v_ouvrage_id INT;
    DECLARE v_date_retour DATE;
    DECLARE v_existe INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_existe
    FROM emprunt
    WHERE id = p_emprunt_id;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Emprunt introuvable';
    END IF;

    SELECT ouvrage_id, date_retour
    INTO v_ouvrage_id, v_date_retour
    FROM emprunt
    WHERE id = p_emprunt_id
    FOR UPDATE;

    IF v_date_retour IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cet ouvrage est deja retourne';
    END IF;

    UPDATE emprunt
    SET date_retour = CURDATE()
    WHERE id = p_emprunt_id;

    UPDATE ouvrage
    SET disponible = TRUE
    WHERE id = v_ouvrage_id;

    COMMIT;
END$$

DELIMITER ;

SELECT * FROM auteur;
SELECT * FROM ouvrage;
SELECT * FROM abonne;
SELECT * FROM emprunt;
