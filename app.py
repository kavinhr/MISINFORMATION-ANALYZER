import os
os.environ['PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION'] = 'python'
from flask import Flask, jsonify, request
import mysql.connector
import datetime
import requests
import urllib.parse
import xml.etree.ElementTree as ET
from dotenv import load_dotenv

load_dotenv()

# Use absolute path for the frontend folder so it works regardless of where the script is run from
frontend_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'frontend')
app = Flask(__name__, static_folder=frontend_dir, static_url_path='/')

def get_db_connection():
    # Connect to the local MySQL DBMS
    return mysql.connector.connect(
        host="localhost",
        user="root",
        password="Kavin0802#",      # IMPORTANT: Edit this to match your local MySQL root password
        database="MisinfoAnalyzer"
    )

@app.route('/')
def serve_index():
    # Serves the main HTML interface
    return app.send_static_file('index.html')

@app.route('/api/content', methods=['GET'])
def get_all_content():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT c.title, s.name as source, cat.name as category, a.threat_classification 
            FROM Content c
            JOIN Source s ON c.source_id = s.source_id
            JOIN Category cat ON c.category_id = cat.category_id
            LEFT JOIN AI_Analysis a ON c.content_id = a.content_id
            ORDER BY c.content_id DESC LIMIT 50
        """)
        result = cursor.fetchall()
        cursor.close()
        conn.close()
        return jsonify(result)
    except mysql.connector.Error as err:
        return jsonify({"error": f"Database Error: {str(err)}. Did you run schema.sql and set the correct password in app.py?"}), 500

@app.route('/api/propagation-stats', methods=['GET'])
def get_stats():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT c.title, SUM(m.reach_count) as total_reach, MAX(m.virality_score) as max_virality
            FROM Content c
            JOIN User_Content_Interaction u ON c.content_id = u.content_id
            JOIN Propagation_Event pe ON u.interaction_id = pe.interaction_id
            JOIN Propagation_Metrics m ON pe.event_id = m.event_id
            GROUP BY c.content_id, c.title
            ORDER BY total_reach DESC LIMIT 5
        """)
        result = cursor.fetchall()
        for row in result:
            row['total_reach'] = float(row['total_reach']) if row['total_reach'] is not None else 0
            row['max_virality'] = float(row['max_virality']) if row['max_virality'] is not None else 0
        cursor.close()
        conn.close()
        return jsonify(result)
    except mysql.connector.Error as err:
        return jsonify({"error": str(err)}), 500

def analyze_with_ai(text):
    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        # Fallback to heuristic
        text_lower = text.lower()
        high_threat_keywords = ['hoax', 'fake', 'secret', 'coverup', 'illuminati', 'microchip', 'fraud']
        medium_threat_keywords = ['shocking', 'unbelievable', 'rumor', 'scandal', 'leak']
        
        threat = 'Low'
        explanation = "No threatening keywords found. Standard structured text (AI API Key not set)."
        if any(kw in text_lower for kw in high_threat_keywords):
            threat = 'High'
            explanation = "Detected severe conspiracy or absolute misinformation keywords indicating high harm."
        elif any(kw in text_lower for kw in medium_threat_keywords):
            threat = 'Medium'
            explanation = "Detected sensationalist or unverified rumor keywords."
        return threat, explanation

    try:
        import google.generativeai as genai
        genai.configure(api_key=api_key)
        model = genai.GenerativeModel('gemini-2.5-flash')
        prompt = f"""
        Analyze the following news headline or snippet for misinformation, clickbait, or conspiracy theories.
        Classify the threat level as exactly one of: 'Low', 'Medium', or 'High'.
        Provide a very brief 1-2 sentence explanation.
        Format your response exactly like this:
        Threat: [Low/Medium/High]
        Explanation: [Your explanation]
        
        Text to analyze: "{text}"
        """
        response = model.generate_content(prompt)
        result = response.text
        
        threat = 'Low'
        explanation = "AI analysis completed."
        
        for line in result.split('\n'):
            if line.startswith('Threat:'):
                parsed_threat = line.replace('Threat:', '').strip()
                if parsed_threat in ['Low', 'Medium', 'High']:
                    threat = parsed_threat
            elif line.startswith('Explanation:'):
                explanation = line.replace('Explanation:', '').strip()
                
        return threat, explanation
    except Exception as e:
        return 'Low', f"AI Analysis failed: {str(e)}"

@app.route('/api/analyze', methods=['POST'])
def analyze_text():
    data = request.json
    text = data.get('text', '')
    threat, explanation = analyze_with_ai(text)
    return jsonify({
        "threat_classification": threat,
        "explanation": explanation
    })

@app.route('/api/search-live-news', methods=['POST'])
def search_live_news():
    try:
        data = request.json or {}
        keyword = data.get('keyword', 'India News')
        
        feed_url = f'https://news.google.com/rss/search?q={urllib.parse.quote(keyword)}&hl=en-IN&gl=IN&ceid=IN:en'
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36'
        }
        response = requests.get(feed_url, headers=headers, timeout=15)
        response.raise_for_status()
        
        root = ET.fromstring(response.content)
        channel = root.find('channel')
        
        conn = get_db_connection()
        cursor = conn.cursor()
        
        feed_title = channel.find('title').text if channel is not None and channel.find('title') is not None else 'Google News'
        source_name = f"Google News: {keyword}"
        cursor.execute("SELECT source_id FROM Source WHERE name = %s", (source_name,))
        source_row = cursor.fetchone()
        if source_row:
            source_id = source_row[0]
        else:
            cursor.execute("INSERT INTO Source (name, url, reliability_score) VALUES (%s, %s, 85.0)", (source_name, feed_url))
            source_id = cursor.lastrowid
            
        category_id = 8 # Defaulting to World News category
        
        added_count = 0
        items = channel.findall('item') if channel is not None else []
        for item in items[:8]: # Get top 8 headlines
            title = item.find('title').text if item.find('title') is not None else 'No Title'
            description = item.find('description').text if item.find('description') is not None else title
            
            cursor.execute("SELECT content_id FROM Content WHERE title = %s", (title,))
            if cursor.fetchone():
                continue
                
            published_at = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
            threat, explanation = analyze_with_ai(title)
            
            cursor.execute("""
                INSERT INTO Content (title, body, published_at, source_id, category_id, is_flagged)
                VALUES (%s, %s, %s, %s, %s, %s)
            """, (title, description, published_at, source_id, category_id, threat == 'High'))
            
            content_id = cursor.lastrowid
            
            cursor.execute("""
                INSERT INTO AI_Analysis (content_id, threat_classification, confidence_score, explanation)
                VALUES (%s, %s, 90.0, %s)
            """, (content_id, threat, explanation))
            
            added_count += 1
            
        conn.commit()
        cursor.close()
        conn.close()
        
        return jsonify({"message": f"Successfully fetched and analyzed {added_count} new articles for '{keyword}'."})
    except Exception as e:
        print("Error fetching news:", e)
        return jsonify({"error": str(e)}), 500

@app.route('/api/threat-stats', methods=['GET'])
def threat_stats():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT threat_classification, COUNT(*) as count 
            FROM AI_Analysis 
            GROUP BY threat_classification
        """)
        result = cursor.fetchall()
        cursor.close()
        conn.close()
        
        stats = {"High": 0, "Medium": 0, "Low": 0}
        for row in result:
            cls = row['threat_classification']
            if cls in stats:
                stats[cls] = row['count']
        return jsonify(stats)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/api/admin/injections', methods=['GET'])
def get_admin_injections():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT c.title, c.published_at, s.url as source_url, a.threat_classification
            FROM Content c
            JOIN Source s ON c.source_id = s.source_id
            LEFT JOIN AI_Analysis a ON c.content_id = a.content_id
            ORDER BY c.content_id DESC
            LIMIT 15
        """)
        result = cursor.fetchall()
        cursor.close()
        conn.close()
        return jsonify(result)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    # Starts local API Backend Server
    print("Backend Running... Open http://localhost:5000 in your browser.")
    app.run(debug=True, port=5000)
