-- 1. Detect Highly Propagated Misinformation
-- Explanation: Finds all content flagged as "High" threat where reach count exceeds 10,000 users.
-- Expected output: Content title, the total reach it gained, and its threat classification.
SELECT c.title, SUM(pm.reach_count) AS total_reach, a.threat_classification
FROM Content c
JOIN AI_Analysis a ON c.content_id = a.content_id
JOIN User_Content_Interaction uci ON c.content_id = uci.content_id
JOIN Propagation_Event pe ON uci.interaction_id = pe.interaction_id
JOIN Propagation_Metrics pm ON pe.event_id = pm.event_id
WHERE a.threat_classification = 'High'
GROUP BY c.content_id, c.title, a.threat_classification
HAVING total_reach > 10000
ORDER BY total_reach DESC;

-- 2. Rank Sources by Credibility (with Flagged ratio calculation)
-- Explanation: Ranks sources based on their base reliability score while aggregating how many of their articles were actually flagged.
-- Expected output: Source Name, base reliability score, total output volume, and count of flagged articles.
SELECT s.name AS SourceName, s.reliability_score AS Reliability,
       COUNT(c.content_id) AS TotalContent,
       SUM(CASE WHEN c.is_flagged = TRUE THEN 1 ELSE 0 END) AS FlaggedCount
FROM Source s
JOIN Content c ON s.source_id = c.source_id
GROUP BY s.source_id, s.name, s.reliability_score
ORDER BY s.reliability_score DESC;

-- 3. Identify High-Risk Categories
-- Explanation: Aggregates how many "High" threat misinformative articles belong to each category.
-- Expected output: Category Name and the count of high-threat articles inside it.
SELECT cat.name AS CategoryName, COUNT(c.content_id) AS HighThreatItems
FROM Category cat
JOIN Content c ON cat.category_id = c.category_id
JOIN AI_Analysis a ON c.content_id = a.content_id
WHERE a.threat_classification = 'High'
GROUP BY cat.category_id, cat.name
ORDER BY HighThreatItems DESC;

-- 4. Analyze User Engagement vs Spread (Bot vs Human)
-- Explanation: Compares the total reach generation power between synthetic Bot accounts and real human accounts.
-- Expected output: is_bot status (0 or 1), Total direct interactions made by them, and resulting wide-scale reach generated.
SELECT u.is_bot AS 'IsBot', COUNT(uci.interaction_id) AS TotalInteractions,
       SUM(pm.reach_count) AS TotalReachGenerated
FROM User u
JOIN User_Content_Interaction uci ON u.user_id = uci.user_id
JOIN Propagation_Event pe ON uci.interaction_id = pe.interaction_id
JOIN Propagation_Metrics pm ON pe.event_id = pm.event_id
GROUP BY u.is_bot;

-- 5. Detect Viral Content using Subqueries and Functions
-- Explanation: Uses the custom CalculateRiskLevel function and a subquery to detect content achieving severe virality metrics alongside high risk analysis.
-- Expected Output: Content Title, Total aggregated virality score, and calculated logical Risk Level string (e.g. 'CRITICAL').
SELECT 
    c.title,
    (SELECT SUM(virality_score) FROM Propagation_Event pe 
     JOIN Propagation_Metrics pm ON pe.event_id = pm.event_id 
     WHERE pe.interaction_id IN (SELECT interaction_id FROM User_Content_Interaction WHERE content_id = c.content_id)) AS TotalVirality,
    CalculateRiskLevel(MAX(a.threat_classification), 85.00) AS RiskLevel
FROM Content c
JOIN AI_Analysis a ON c.content_id = a.content_id
GROUP BY c.content_id, c.title
HAVING TotalVirality > 50
ORDER BY TotalVirality DESC;
