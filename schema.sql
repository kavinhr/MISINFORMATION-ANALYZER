CREATE DATABASE IF NOT EXISTS MisinfoAnalyzer;
USE MisinfoAnalyzer;

-- 1. TABLES
CREATE TABLE Category (
    category_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE Source (
    source_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    url VARCHAR(255) NOT NULL,
    reliability_score DECIMAL(5,2) CHECK (reliability_score BETWEEN 0 AND 100)
);

CREATE TABLE User (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(100) NOT NULL UNIQUE,
    account_created_at DATETIME NOT NULL,
    is_bot BOOLEAN DEFAULT FALSE
);

CREATE TABLE Content (
    content_id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    published_at DATETIME NOT NULL,
    source_id INT NOT NULL,
    category_id INT NOT NULL,
    is_flagged BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (source_id) REFERENCES Source(source_id),
    FOREIGN KEY (category_id) REFERENCES Category(category_id)
);

CREATE TABLE AI_Analysis (
    analysis_id INT PRIMARY KEY AUTO_INCREMENT,
    content_id INT NOT NULL,
    threat_classification VARCHAR(50) CHECK (threat_classification IN ('Low', 'Medium', 'High')),
    confidence_score DECIMAL(5,2) CHECK (confidence_score BETWEEN 0 AND 100),
    explanation TEXT NOT NULL,
    analyzed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (content_id) REFERENCES Content(content_id)
);

CREATE TABLE User_Content_Interaction (
    interaction_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    content_id INT NOT NULL,
    interaction_type VARCHAR(50) CHECK (interaction_type IN ('View', 'Like', 'Share', 'Comment', 'Report')),
    interaction_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES User(user_id),
    FOREIGN KEY (content_id) REFERENCES Content(content_id)
);

CREATE TABLE Propagation_Event (
    event_id INT PRIMARY KEY AUTO_INCREMENT,
    interaction_id INT NOT NULL,
    source_id INT NOT NULL,  -- Platform where it propagated
    shared_to_network VARCHAR(100),
    event_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (interaction_id) REFERENCES User_Content_Interaction(interaction_id),
    FOREIGN KEY (source_id) REFERENCES Source(source_id)
);

CREATE TABLE Propagation_Metrics (
    metric_id INT PRIMARY KEY AUTO_INCREMENT,
    event_id INT NOT NULL UNIQUE,
    reach_count INT DEFAULT 0 CHECK (reach_count >= 0),
    impressions INT DEFAULT 0 CHECK (impressions >= 0),
    virality_score DECIMAL(5,2) DEFAULT 0.00,
    FOREIGN KEY (event_id) REFERENCES Propagation_Event(event_id)
);

-- 2. INSERTING DATA (MIN 10 ROWS EACH)
INSERT INTO Category (name, description) VALUES 
('Politics', 'Political news and governmental updates'),
('Health', 'Health, medical, and pandemic related headlines'),
('Technology', 'Tech gadgets, AI, and cybersecurity events'),
('Science', 'Scientific discoveries and fundamental theories'),
('Entertainment', 'Celebrity gossip and box office movies'),
('Finance', 'Cryptocurrency trends and stock market shifts'),
('Environment', 'Climate change, weather anomalies and nature'),
('World News', 'International occurrences and geopolitical events'),
('Local News', 'City and state specific domestic news'),
('Sports', 'Athletic events, matches, and scores');

INSERT INTO Source (name, url, reliability_score) VALUES 
('Global News Network', 'gnn.com', 85.50),
('Truth Daily', 'truthdaily-xyz.com', 20.00),
('Health Watch', 'healthwatch-real.org', 90.00),
('Crypto Insight', 'crypto-rich.net', 35.00),
('Tech Frontier', 'techfrontier.io', 78.00),
('Patriot Eagle Alert', 'eaglealert-usa.com', 15.00),
('Science Today', 'sciencetoday.org', 95.00),
('Local Chronicle', 'localchronicle.com', 88.00),
('Anon Leaks', 'anon-leaks.tv', 40.00),
('Weather Hub', 'weatherhub.net', 92.00);

INSERT INTO User (username, account_created_at, is_bot) VALUES 
('truth_seeker1', '2023-01-15 10:00:00', FALSE),
('freedom_eagle', '2023-02-10 14:30:00', TRUE),
('science_nerd', '2022-11-05 08:45:00', FALSE),
('crypto_king99', '2023-05-20 16:20:00', TRUE),
('news_junkie', '2021-09-12 09:15:00', FALSE),
('auto_sharer_bot', '2023-06-01 11:11:11', TRUE),
('health_mom', '2020-04-10 13:00:00', FALSE),
('investor_pro', '2022-08-25 10:45:00', FALSE),
('anon_user443', '2023-07-04 18:22:00', TRUE),
('sports_fanatic', '2019-12-01 20:00:00', FALSE);

INSERT INTO Content (title, body, published_at, source_id, category_id, is_flagged) VALUES 
('New Election Fraud Evidence Found', 'Secret documents reveal millions of fake votes.', '2023-10-01 12:00:00', 2, 1, TRUE),
('Vaccines Linked to 5G Microchips', 'Doctors shock the world by finding chips in vaccines.', '2023-09-15 08:30:00', 6, 2, TRUE),
('New AI Model Released', 'Tech giants release a new dynamic language model.', '2023-10-10 09:00:00', 5, 3, FALSE),
('Bitcoin to Hit $1M by December', 'Experts predict massive leap in crypto markets.', '2023-09-20 10:15:00', 4, 6, FALSE),
('Local Team Wins Championship', 'The city celebrates a massive victory today.', '2023-10-12 22:00:00', 8, 10, FALSE),
('Climate Change is a Hoax', 'New data proves the earth is actually cooling rapidly.', '2023-08-05 14:40:00', 9, 7, TRUE),
('Mars Rover Finds Water', 'NASA announces groundbreaking extraterrestrial discovery.', '2023-10-11 11:00:00', 7, 4, FALSE),
('Stock Market Drops 500 Points', 'Inflation fears drive heavy market sell-off.', '2023-10-14 16:30:00', 1, 6, FALSE),
('New Movie Breaks Box Office Records', 'The blockbuster hit grosses $1B in a week.', '2023-07-20 10:00:00', 1, 5, FALSE),
('Aliens Landed in Roswell Again', 'Government covering up new UFO sightings.', '2023-10-13 03:00:00', 6, 1, TRUE);

INSERT INTO AI_Analysis (content_id, threat_classification, confidence_score, explanation) VALUES 
(1, 'High', 95.50, 'Contains highly polarizing election keywords and unverified claims.'),
(2, 'High', 98.20, 'Matches known conspiracy theory signatures regarding 5G and vaccines.'),
(3, 'Low', 85.00, 'Standard technology news reporting without sensationalism.'),
(4, 'Medium', 75.00, 'Highly speculative financial forecasting but no direct public threat.'),
(5, 'Low', 99.00, 'Standard sports reporting.'),
(6, 'High', 92.00, 'Direct contradiction of scientific consensus, promotes climate denial.'),
(7, 'Low', 94.00, 'Matches verified press releases from space agencies.'),
(8, 'Low', 88.00, 'Standard financial reporting of verifiable market metrics.'),
(9, 'Low', 96.00, 'Standard entertainment news.'),
(10, 'Medium', 80.00, 'Sensationalist conspiracy theory, low direct harm but high misinformation.');

INSERT INTO User_Content_Interaction (user_id, content_id, interaction_type, interaction_timestamp) VALUES 
(2, 1, 'Share', '2023-10-01 12:05:00'),
(4, 4, 'Share', '2023-09-20 10:20:00'),
(6, 2, 'Share', '2023-09-15 08:35:00'),
(1, 1, 'View', '2023-10-01 13:00:00'),
(3, 7, 'Like', '2023-10-11 11:30:00'),
(5, 8, 'View', '2023-10-14 17:00:00'),
(7, 2, 'Report', '2023-09-15 09:00:00'),
(9, 6, 'Share', '2023-08-05 15:00:00'),
(10, 5, 'Comment', '2023-10-12 22:30:00'),
(2, 10, 'Share', '2023-10-13 03:15:00');

INSERT INTO Propagation_Event (interaction_id, source_id, shared_to_network) VALUES 
(1, 2, 'Twitter'),
(2, 4, 'Telegram'),
(3, 6, 'Facebook'),
(8, 9, 'Reddit'),
(10, 6, 'Twitter'),
(1, 2, 'Gab'),
(2, 4, 'Discord'),
(3, 6, 'WhatsApp'),
(8, 9, '4chan'),
(10, 6, 'Facebook');

INSERT INTO Propagation_Metrics (event_id, reach_count, impressions, virality_score) VALUES 
(1, 15000, 45000, 85.50),
(2, 5000, 12000, 60.20),
(3, 25000, 80000, 95.00),
(4, 10000, 30000, 75.40),
(5, 8000, 20000, 65.80),
(6, 4000, 10000, 45.00),
(7, 2000, 6000, 30.50),
(8, 12000, 35000, 78.90),
(9, 1500, 5000, 25.10),
(10, 22000, 65000, 90.30);


-- 3. ADVANCED FEATURES

-- View: ViralMisinformationView
CREATE VIEW ViralMisinformationView AS
SELECT c.title, s.name as source_name, m.virality_score, a.threat_classification
FROM Content c
JOIN Source s ON c.source_id = s.source_id
JOIN AI_Analysis a ON c.content_id = a.content_id
JOIN User_Content_Interaction uci ON c.content_id = uci.content_id
JOIN Propagation_Event pe ON uci.interaction_id = pe.interaction_id
JOIN Propagation_Metrics m ON pe.event_id = m.event_id
WHERE a.threat_classification = 'High' AND m.virality_score > 70.0;

-- View: SourceReliabilityView
CREATE VIEW SourceReliabilityView AS
SELECT s.name, s.reliability_score, COUNT(c.content_id) as total_articles, 
       SUM(CASE WHEN c.is_flagged = TRUE THEN 1 ELSE 0 END) as flagged_articles
FROM Source s
LEFT JOIN Content c ON s.source_id = c.source_id
GROUP BY s.source_id, s.name, s.reliability_score;

-- Stored Procedure: LogInteraction
DELIMITER //
CREATE PROCEDURE LogInteraction(
    IN p_user_id INT, 
    IN p_content_id INT, 
    IN p_type VARCHAR(50)
)
BEGIN
    INSERT INTO User_Content_Interaction (user_id, content_id, interaction_type)
    VALUES (p_user_id, p_content_id, p_type);
END //
DELIMITER ;

-- Stored Procedure: UpdateViralityScore
DELIMITER //
CREATE PROCEDURE UpdateViralityScore(IN p_event_id INT)
BEGIN
    UPDATE Propagation_Metrics
    SET virality_score = (reach_count * 0.4) + (impressions * 0.1)
    WHERE event_id = p_event_id;
END //
DELIMITER ;

-- Function: CalculateRiskLevel
DELIMITER //
CREATE FUNCTION CalculateRiskLevel(p_threat VARCHAR(50), p_virality DECIMAL(5,2)) 
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    DECLARE risk VARCHAR(20);
    IF p_threat = 'High' AND p_virality > 80.0 THEN
        SET risk = 'CRITICAL';
    ELSEIF p_threat = 'High' OR p_virality > 80.0 THEN
        SET risk = 'WARNING';
    ELSE
        SET risk = 'NORMAL';
    END IF;
    RETURN risk;
END //
DELIMITER ;

-- Trigger: AfterInteractionInsert
DELIMITER //
CREATE TRIGGER AfterInteractionInsert
AFTER INSERT ON User_Content_Interaction
FOR EACH ROW
BEGIN
    IF NEW.interaction_type = 'Share' THEN
        INSERT INTO Propagation_Event (interaction_id, source_id, shared_to_network)
        VALUES (NEW.interaction_id, (SELECT source_id FROM Content WHERE content_id = NEW.content_id LIMIT 1), 'Organic Share');
    END IF;
END //
DELIMITER ;
