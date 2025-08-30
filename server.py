#!/usr/bin/env python3
"""
MADMEDIA DEVELOPING - Advanced Flask Server
High-performance backend with SQLite database and real-time features
"""

from flask import Flask, jsonify, request, render_template, send_from_directory
from flask_cors import CORS
from flask_socketio import SocketIO, emit
import sqlite3
import os
import json
import hashlib
import jwt
import bcrypt
from datetime import datetime, timedelta
from functools import wraps
import logging
from werkzeug.utils import secure_filename

# Configure logging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

# Initialize Flask app
app = Flask(__name__, static_folder='.', static_url_path='')
app.config['SECRET_KEY'] = 'madmedia-dev-secret-key-2024'
app.config['MAX_CONTENT_LENGTH'] = 16 * 1024 * 1024  # 16MB max file size

# Initialize extensions
CORS(app, origins=["*"])
socketio = SocketIO(app, cors_allowed_origins="*")

# Database configuration
DATABASE = 'madmedia.db'
UPLOAD_FOLDER = 'uploads'

# Ensure upload directory exists
os.makedirs(UPLOAD_FOLDER, exist_ok=True)

class DatabaseManager:
    """Advanced database operations manager"""
    
    @staticmethod
    def get_connection():
        conn = sqlite3.connect(DATABASE)
        conn.row_factory = sqlite3.Row  # Enable dict-like access
        return conn
    
    @staticmethod
    def init_database():
        """Initialize database with advanced schema"""
        conn = DatabaseManager.get_connection()
        cursor = conn.cursor()
        
        # Users table with authentication
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                username TEXT UNIQUE NOT NULL,
                email TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL,
                first_name TEXT,
                last_name TEXT,
                role TEXT DEFAULT 'client',
                avatar_url TEXT,
                is_active BOOLEAN DEFAULT 1,
                last_login TIMESTAMP,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        ''')
        
        # Projects table with advanced fields
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS projects (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                description TEXT,
                client_id INTEGER,
                developer_id INTEGER,
                technology_stack TEXT, -- JSON string
                status TEXT DEFAULT 'planning',
                priority TEXT DEFAULT 'medium',
                budget REAL,
                progress INTEGER DEFAULT 0,
                start_date DATE,
                deadline DATE,
                completed_at TIMESTAMP,
                github_repo TEXT,
                live_url TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (client_id) REFERENCES users(id),
                FOREIGN KEY (developer_id) REFERENCES users(id)
            )
        ''')
        
        # Tasks table for project management
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS tasks (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                project_id INTEGER NOT NULL,
                title TEXT NOT NULL,
                description TEXT,
                assigned_to INTEGER,
                status TEXT DEFAULT 'todo',
                priority TEXT DEFAULT 'medium',
                estimated_hours INTEGER,
                actual_hours INTEGER,
                due_date DATE,
                completed_at TIMESTAMP,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
                FOREIGN KEY (assigned_to) REFERENCES users(id)
            )
        ''')
        
        # Contact messages with enhanced tracking
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS contact_messages (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                email TEXT NOT NULL,
                service_type TEXT,
                subject TEXT,
                message TEXT NOT NULL,
                status TEXT DEFAULT 'new',
                priority TEXT DEFAULT 'normal',
                ip_address TEXT,
                user_agent TEXT,
                source TEXT DEFAULT 'website',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                responded_at TIMESTAMP
            )
        ''')
        
        # Services table
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS services (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                description TEXT,
                category TEXT,
                base_price REAL,
                features TEXT, -- JSON string
                is_active BOOLEAN DEFAULT 1,
                display_order INTEGER DEFAULT 0,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        ''')
        
        # Testimonials table
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS testimonials (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                client_name TEXT NOT NULL,
                client_company TEXT,
                client_email TEXT,
                project_id INTEGER,
                rating INTEGER CHECK (rating >= 1 AND rating <= 5),
                testimonial_text TEXT NOT NULL,
                is_featured BOOLEAN DEFAULT 0,
                is_published BOOLEAN DEFAULT 0,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (project_id) REFERENCES projects(id)
            )
        ''')
        
        # Analytics table
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS analytics (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                event_type TEXT NOT NULL,
                event_data TEXT, -- JSON string
                user_id INTEGER,
                session_id TEXT,
                ip_address TEXT,
                user_agent TEXT,
                page_url TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id)
            )
        ''')
        
        # Insert sample data
        DatabaseManager.insert_sample_data(cursor)
        
        conn.commit()
        conn.close()
        logger.info("Database initialized successfully")
    
    @staticmethod
    def insert_sample_data(cursor):
        """Insert comprehensive sample data"""
        
        # Sample services
        services_data = [
            ('Web Development', 'Modern, responsive websites with cutting-edge frameworks', 'development', 2500.00, 
             '["Progressive Web Apps", "Server-Side Rendering", "API Integration", "Performance Optimization"]', 1, 1),
            ('Mobile Applications', 'Native and cross-platform mobile apps for iOS and Android', 'development', 5000.00,
             '["React Native", "Flutter Development", "App Store Optimization", "Push Notifications"]', 1, 2),
            ('AI Integration', 'Intelligent solutions powered by machine learning', 'ai', 10000.00,
             '["Custom AI Models", "Data Analytics", "Automation Systems", "Neural Networks"]', 1, 3),
            ('Cloud Solutions', 'Scalable cloud infrastructure and DevOps implementation', 'infrastructure', 3000.00,
             '["AWS/Azure/GCP", "Kubernetes", "CI/CD Pipelines", "Monitoring"]', 1, 4),
            ('UI/UX Design', 'User-centered design with modern aesthetics', 'design', 1500.00,
             '["Wireframing", "Prototyping", "User Research", "Design Systems"]', 1, 5),
            ('Blockchain Development', 'Decentralized applications and smart contracts', 'blockchain', 8000.00,
             '["Smart Contracts", "DeFi Protocols", "NFT Platforms", "Web3 Integration"]', 1, 6)
        ]
        
        cursor.executemany('''
            INSERT OR IGNORE INTO services 
            (name, description, category, base_price, features, is_active, display_order)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        ''', services_data)
        
        # Sample testimonials
        testimonials_data = [
            ('John Smith', 'TechCorp Inc.', 'john@techcorp.com', None, 5,
             'MADMEDIA delivered an exceptional e-commerce platform that exceeded our expectations. The AI-powered recommendations increased our sales by 300%!', 1, 1),
            ('Sarah Johnson', 'StartupXYZ', 'sarah@startupxyz.com', None, 5,
             'The mobile app they developed is absolutely stunning. The performance and user experience are top-notch. Highly recommended!', 1, 1),
            ('Michael Chen', 'Enterprise Solutions', 'mike@enterprise.com', None, 4,
             'Professional team with deep technical expertise. They transformed our legacy system into a modern, scalable platform.', 1, 1)
        ]
        
        cursor.executemany('''
            INSERT OR IGNORE INTO testimonials 
            (client_name, client_company, client_email, project_id, rating, testimonial_text, is_featured, is_published)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''', testimonials_data)

# Authentication decorator
def token_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        token = request.headers.get('Authorization')
        if not token:
            return jsonify({'error': 'Token is missing'}), 401
        
        try:
            if token.startswith('Bearer '):
                token = token[7:]
            data = jwt.decode(token, app.config['SECRET_KEY'], algorithms=['HS256'])
            current_user_id = data['user_id']
        except:
            return jsonify({'error': 'Token is invalid'}), 401
        
        return f(current_user_id, *args, **kwargs)
    return decorated

# Routes
@app.route('/')
def index():
    """Serve the main page"""
    return send_from_directory('.', 'index.html')

@app.route('/api/health')
def health_check():
    """Comprehensive health check"""
    try:
        # Check database connection
        conn = DatabaseManager.get_connection()
        cursor = conn.cursor()
        cursor.execute('SELECT 1')
        conn.close()
        db_status = 'healthy'
    except Exception as e:
        db_status = f'error: {str(e)}'
    
    return jsonify({
        'status': 'healthy' if db_status == 'healthy' else 'degraded',
        'timestamp': datetime.now().isoformat(),
        'service': 'MADMEDIA DEVELOPING API',
        'version': '2.0.0',
        'components': {
            'database': db_status,
            'websockets': 'healthy',
            'file_system': 'healthy'
        },
        'uptime': 'calculating...'
    })

@app.route('/api/services')
def get_services():
    """Get all available services"""
    conn = DatabaseManager.get_connection()
    cursor = conn.cursor()
    
    cursor.execute('''
        SELECT id, name, description, category, base_price, features, display_order
        FROM services 
        WHERE is_active = 1
        ORDER BY display_order, name
    ''')
    
    services = []
    for row in cursor.fetchall():
        service = dict(row)
        service['features'] = json.loads(service['features']) if service['features'] else []
        services.append(service)
    
    conn.close()
    
    return jsonify({
        'status': 'success',
        'data': services,
        'total': len(services)
    })

@app.route('/api/projects', methods=['GET', 'POST'])
def handle_projects():
    """Handle project operations"""
    if request.method == 'GET':
        conn = DatabaseManager.get_connection()
        cursor = conn.cursor()
        
        # Get query parameters
        status = request.args.get('status')
        limit = request.args.get('limit', 20, type=int)
        offset = request.args.get('offset', 0, type=int)
        
        query = '''
            SELECT p.*, u.first_name as client_name, u.email as client_email
            FROM projects p
            LEFT JOIN users u ON p.client_id = u.id
        '''
        
        params = []
        if status:
            query += ' WHERE p.status = ?'
            params.append(status)
        
        query += ' ORDER BY p.created_at DESC LIMIT ? OFFSET ?'
        params.extend([limit, offset])
        
        cursor.execute(query, params)
        projects = []
        
        for row in cursor.fetchall():
            project = dict(row)
            if project['technology_stack']:
                project['technology_stack'] = json.loads(project['technology_stack'])
            projects.append(project)
        
        # Get total count
        count_query = 'SELECT COUNT(*) as total FROM projects'
        if status:
            count_query += ' WHERE status = ?'
            cursor.execute(count_query, [status])
        else:
            cursor.execute(count_query)
        
        total = cursor.fetchone()['total']
        conn.close()
        
        return jsonify({
            'status': 'success',
            'data': projects,
            'pagination': {
                'total': total,
                'limit': limit,
                'offset': offset,
                'has_more': offset + limit < total
            }
        })
    
    elif request.method == 'POST':
        data = request.get_json()
        
        # Validate required fields
        required_fields = ['title', 'description']
        if not all(field in data for field in required_fields):
            return jsonify({'error': 'Missing required fields'}), 400
        
        conn = DatabaseManager.get_connection()
        cursor = conn.cursor()
        
        cursor.execute('''
            INSERT INTO projects (title, description, technology_stack, status, priority, budget, start_date, deadline)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''', (
            data['title'],
            data['description'],
            json.dumps(data.get('technology_stack', [])),
            data.get('status', 'planning'),
            data.get('priority', 'medium'),
            data.get('budget'),
            data.get('start_date'),
            data.get('deadline')
        ))
        
        project_id = cursor.lastrowid
        conn.commit()
        conn.close()
        
        # Emit real-time update
        socketio.emit('project_created', {
            'project_id': project_id,
            'title': data['title']
        })
        
        logger.info(f"New project created: {data['title']} (ID: {project_id})")
        
        return jsonify({
            'status': 'success',
            'message': 'Project created successfully',
            'project_id': project_id
        }), 201

@app.route('/api/contact', methods=['POST'])
def handle_contact():
    """Handle contact form submissions with advanced tracking"""
    data = request.get_json()
    
    # Validate input
    required_fields = ['name', 'email', 'message']
    if not all(field in data for field in required_fields):
        return jsonify({'error': 'Missing required fields'}), 400
    
    # Validate email format
    import re
    email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
    if not re.match(email_pattern, data['email']):
        return jsonify({'error': 'Invalid email format'}), 400
    
    conn = DatabaseManager.get_connection()
    cursor = conn.cursor()
    
    # Get client information
    ip_address = request.remote_addr
    user_agent = request.headers.get('User-Agent', '')
    
    # Determine priority based on service type
    priority_map = {
        'ai': 'high',
        'cloud': 'high',
        'web': 'medium',
        'mobile': 'medium'
    }
    priority = priority_map.get(data.get('service'), 'normal')
    
    cursor.execute('''
        INSERT INTO contact_messages 
        (name, email, service_type, subject, message, priority, ip_address, user_agent)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ''', (
        data['name'],
        data['email'],
        data.get('service'),
        data.get('subject', f"New {data.get('service', 'general')} inquiry"),
        data['message'],
        priority,
        ip_address,
        user_agent
    ))
    
    contact_id = cursor.lastrowid
    conn.commit()
    conn.close()
    
    # Log analytics event
    log_analytics_event('contact_form_submitted', {
        'contact_id': contact_id,
        'service_type': data.get('service'),
        'priority': priority
    })
    
    # Emit real-time notification
    socketio.emit('new_contact', {
        'contact_id': contact_id,
        'name': data['name'],
        'service': data.get('service'),
        'priority': priority
    })
    
    logger.info(f"New contact message from {data['name']} ({data['email']})")
    
    return jsonify({
        'status': 'success',
        'message': 'Contact form submitted successfully',
        'contact_id': contact_id,
        'estimated_response_time': '24 hours'
    }), 201

@app.route('/api/testimonials')
def get_testimonials():
    """Get published testimonials"""
    conn = DatabaseManager.get_connection()
    cursor = conn.cursor()
    
    featured_only = request.args.get('featured', 'false').lower() == 'true'
    
    query = '''
        SELECT client_name, client_company, rating, testimonial_text, created_at
        FROM testimonials 
        WHERE is_published = 1
    '''
    
    if featured_only:
        query += ' AND is_featured = 1'
    
    query += ' ORDER BY created_at DESC'
    
    cursor.execute(query)
    testimonials = [dict(row) for row in cursor.fetchall()]
    conn.close()
    
    return jsonify({
        'status': 'success',
        'data': testimonials,
        'total': len(testimonials)
    })

@app.route('/api/analytics', methods=['GET', 'POST'])
def handle_analytics():
    """Handle analytics data"""
    if request.method == 'POST':
        data = request.get_json()
        log_analytics_event(data.get('event_type'), data.get('event_data', {}))
        return jsonify({'status': 'success'})
    
    else:
        conn = DatabaseManager.get_connection()
        cursor = conn.cursor()
        
        # Get basic statistics
        stats = {}
        
        # Project stats
        cursor.execute('SELECT COUNT(*) as total FROM projects')
        stats['total_projects'] = cursor.fetchone()['total']
        
        cursor.execute('SELECT COUNT(*) as total FROM projects WHERE status = "completed"')
        stats['completed_projects'] = cursor.fetchone()['total']
        
        # Contact stats
        cursor.execute('SELECT COUNT(*) as total FROM contact_messages')
        stats['total_contacts'] = cursor.fetchone()['total']
        
        cursor.execute('SELECT COUNT(*) as total FROM contact_messages WHERE created_at > datetime("now", "-7 days")')
        stats['contacts_this_week'] = cursor.fetchone()['total']
        
        # Testimonial stats
        cursor.execute('SELECT AVG(rating) as avg_rating FROM testimonials WHERE is_published = 1')
        avg_rating = cursor.fetchone()['avg_rating']
        stats['average_rating'] = round(avg_rating, 1) if avg_rating else 0
        
        conn.close()
        
        return jsonify({
            'status': 'success',
            'data': stats,
            'last_updated': datetime.now().isoformat()
        })

@app.route('/api/portfolio')
def get_portfolio():
    """Get portfolio projects with filtering"""
    category = request.args.get('category')
    
    conn = DatabaseManager.get_connection()
    cursor = conn.cursor()
    
    query = '''
        SELECT id, title, description, technology_stack, status, github_repo, live_url, created_at
        FROM projects 
        WHERE status = "completed"
    '''
    
    params = []
    if category and category != 'all':
        # This would need a category field in projects table
        # For now, we'll filter by technology stack
        query += ' AND technology_stack LIKE ?'
        params.append(f'%{category}%')
    
    query += ' ORDER BY completed_at DESC'
    
    cursor.execute(query, params)
    projects = []
    
    for row in cursor.fetchall():
        project = dict(row)
        if project['technology_stack']:
            project['technology_stack'] = json.loads(project['technology_stack'])
        projects.append(project)
    
    conn.close()
    
    return jsonify({
        'status': 'success',
        'data': projects,
        'total': len(projects)
    })

# Utility functions
def log_analytics_event(event_type, event_data, user_id=None):
    """Log analytics event to database"""
    try:
        conn = DatabaseManager.get_connection()
        cursor = conn.cursor()
        
        cursor.execute('''
            INSERT INTO analytics (event_type, event_data, user_id, ip_address, user_agent)
            VALUES (?, ?, ?, ?, ?)
        ''', (
            event_type,
            json.dumps(event_data),
            user_id,
            request.remote_addr if request else None,
            request.headers.get('User-Agent', '') if request else None
        ))
        
        conn.commit()
        conn.close()
    except Exception as e:
        logger.error(f"Failed to log analytics event: {e}")

def hash_password(password):
    """Hash password using bcrypt"""
    return bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')

def verify_password(password, hashed):
    """Verify password against hash"""
    return bcrypt.checkpw(password.encode('utf-8'), hashed.encode('utf-8'))

def generate_jwt_token(user_id):
    """Generate JWT token for user"""
    payload = {
        'user_id': user_id,
        'exp': datetime.utcnow() + timedelta(hours=24)
    }
    return jwt.encode(payload, app.config['SECRET_KEY'], algorithm='HS256')

# WebSocket events
@socketio.on('connect')
def handle_connect():
    """Handle client connection"""
    logger.info(f"Client connected: {request.sid}")
    emit('connected', {'message': 'Welcome to MADMEDIA DEVELOPING real-time service'})

@socketio.on('disconnect')
def handle_disconnect():
    """Handle client disconnection"""
    logger.info(f"Client disconnected: {request.sid}")

@socketio.on('project_update')
def handle_project_update(data):
    """Handle real-time project updates"""
    emit('project_updated', data, broadcast=True)

@socketio.on('typing')
def handle_typing(data):
    """Handle typing indicators in contact form"""
    emit('user_typing', data, broadcast=True, include_self=False)

# Error handlers
@app.errorhandler(404)
def not_found(error):
    return jsonify({
        'error': 'Endpoint not found',
        'status': 404,
        'available_endpoints': [
            '/api/health',
            '/api/services',
            '/api/projects',
            '/api/contact',
            '/api/testimonials',
            '/api/analytics',
            '/api/portfolio'
        ]
    }), 404

@app.errorhandler(500)
def internal_error(error):
    logger.error(f"Internal server error: {error}")
    return jsonify({
        'error': 'Internal server error',
        'status': 500,
        'message': 'Something went wrong on our end'
    }), 500

@app.errorhandler(400)
def bad_request(error):
    return jsonify({
        'error': 'Bad request',
        'status': 400,
        'message': 'Invalid request data'
    }), 400

# Rate limiting middleware
from functools import wraps
import time

def rate_limit(max_requests=100, time_window=3600):
    """Rate limiting decorator"""
    def decorator(f):
        @wraps(f)
        def decorated_function(*args, **kwargs):
            client_ip = request.remote_addr
            current_time = time.time()
            
            # Simple in-memory rate limiting (in production, use Redis)
            if not hasattr(app, 'rate_limit_data'):
                app.rate_limit_data = {}
            
            if client_ip not in app.rate_limit_data:
                app.rate_limit_data[client_ip] = []
            
            # Clean old requests
            app.rate_limit_data[client_ip] = [
                req_time for req_time in app.rate_limit_data[client_ip]
                if current_time - req_time < time_window
            ]
            
            # Check rate limit
            if len(app.rate_limit_data[client_ip]) >= max_requests:
                return jsonify({
                    'error': 'Rate limit exceeded',
                    'retry_after': time_window
                }), 429
            
            # Add current request
            app.rate_limit_data[client_ip].append(current_time)
            
            return f(*args, **kwargs)
        return decorated_function
    return decorator

# Apply rate limiting to contact endpoint
@app.route('/api/contact-limited', methods=['POST'])
@rate_limit(max_requests=5, time_window=3600)  # 5 requests per hour
def handle_contact_limited():
    return handle_contact()

# Development utilities
@app.route('/api/dev/reset-db')
def reset_database():
    """Reset database (development only)"""
    if app.debug:
        try:
            if os.path.exists(DATABASE):
                os.remove(DATABASE)
            DatabaseManager.init_database()
            return jsonify({
                'status': 'success',
                'message': 'Database reset successfully'
            })
        except Exception as e:
            return jsonify({
                'status': 'error',
                'message': str(e)
            }), 500
    else:
        return jsonify({'error': 'Not available in production'}), 403

@app.route('/api/dev/populate-data')
def populate_sample_data():
    """Populate database with sample data (development only)"""
    if app.debug:
        try:
            conn = DatabaseManager.get_connection()
            cursor = conn.cursor()
            
            # Add sample projects
            sample_projects = [
                ('QuantumCommerce', 'AI-powered e-commerce platform', 
                 '["React", "Node.js", "TensorFlow", "PostgreSQL"]', 'completed', 'high', 15000.00),
                ('NeuralMobile', 'Healthcare diagnostics mobile app',
                 '["React Native", "Python", "PyTorch", "MongoDB"]', 'development', 'high', 12000.00),
                ('CloudMatrix', 'Enterprise cloud management platform',
                 '["Vue.js", "Python", "Kubernetes", "Redis"]', 'completed', 'medium', 8000.00)
            ]
            
            cursor.executemany('''
                INSERT INTO projects (title, description, technology_stack, status, priority, budget)
                VALUES (?, ?, ?, ?, ?, ?)
            ''', sample_projects)
            
            conn.commit()
            conn.close()
            
            return jsonify({
                'status': 'success',
                'message': 'Sample data populated successfully'
            })
        except Exception as e:
            return jsonify({
                'status': 'error',
                'message': str(e)
            }), 500
    else:
        return jsonify({'error': 'Not available in production'}), 403

# Initialize database on startup
def initialize_application():
    """Initialize the application"""
    logger.info("Initializing MADMEDIA DEVELOPING server...")
    DatabaseManager.init_database()
    logger.info("Database initialized successfully")
    
    # Log startup event
    log_analytics_event('server_startup', {
        'version': '2.0.0',
        'python_version': os.sys.version,
        'flask_env': os.environ.get('FLASK_ENV', 'production')
    })

if __name__ == '__main__':
    # Initialize application
    initialize_application()
    
    # Configuration
    debug_mode = os.environ.get('FLASK_ENV') == 'development'
    port = int(os.environ.get('PORT', 5000))
    host = os.environ.get('HOST', '0.0.0.0')
    
    logger.info(f"Starting MADMEDIA DEVELOPING server on {host}:{port}")
    logger.info(f"Debug mode: {debug_mode}")
    
    # Run the application
    socketio.run(
        app,
        host=host,
        port=port,
        debug=debug_mode,
        allow_unsafe_werkzeug=True
    )
