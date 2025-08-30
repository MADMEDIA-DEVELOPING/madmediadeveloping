-- ===============================================
-- MADMEDIA DEVELOPING - Advanced Database Schema
-- Comprehensive database structure for elite software company
-- Compatible with PostgreSQL, MySQL, and SQLite
-- ===============================================

-- Create database (uncomment for MySQL/PostgreSQL)
-- CREATE DATABASE madmedia_dev CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
-- USE madmedia_dev;

-- ===============================================
-- Core Tables
-- ===============================================

-- Users table with advanced authentication
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    phone VARCHAR(20),
    company VARCHAR(100),
    role ENUM('admin', 'developer', 'project_manager', 'client', 'guest') DEFAULT 'client',
    avatar_url VARCHAR(255),
    bio TEXT,
    skills JSON, -- Array of skills for developers
    hourly_rate DECIMAL(8,2), -- For developers
    timezone VARCHAR(50) DEFAULT 'UTC',
    language VARCHAR(10) DEFAULT 'en',
    theme_preference ENUM('dark', 'light', 'auto') DEFAULT 'dark',
    notification_preferences JSON,
    is_active BOOLEAN DEFAULT TRUE,
    is_verified BOOLEAN DEFAULT FALSE,
    last_login TIMESTAMP NULL,
    login_count INT DEFAULT 0,
    failed_login_attempts INT DEFAULT 0,
    locked_until TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_users_email (email),
    INDEX idx_users_role (role),
    INDEX idx_users_active (is_active),
    INDEX idx_users_created (created_at)
);

-- Projects table with comprehensive project management
CREATE TABLE projects (
    id SERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    slug VARCHAR(200) UNIQUE,
    description TEXT,
    detailed_requirements LONGTEXT,
    client_id INT,
    project_manager_id INT,
    lead_developer_id INT,
    
    -- Technical details
    technology_stack JSON,
    repository_url VARCHAR(255),
    staging_url VARCHAR(255),
    production_url VARCHAR(255),
    
    -- Project management
    status ENUM('inquiry', 'planning', 'approved', 'development', 'testing', 'review', 'completed', 'cancelled', 'on_hold') DEFAULT 'inquiry',
    priority ENUM('low', 'medium', 'high', 'urgent', 'critical') DEFAULT 'medium',
    category ENUM('web', 'mobile', 'ai', 'blockchain', 'cloud', 'design', 'consulting') DEFAULT 'web',
    
    -- Financial
    estimated_budget DECIMAL(12,2),
    actual_budget DECIMAL(12,2),
    hourly_rate DECIMAL(8,2),
    total_hours_estimated INT,
    total_hours_actual INT,
    
    -- Timeline
    inquiry_date DATE,
    start_date DATE,
    deadline DATE,
    estimated_completion DATE,
    actual_completion DATE,
    
    -- Progress tracking
    progress_percentage INT DEFAULT 0 CHECK (progress_percentage >= 0 AND progress_percentage <= 100),
    milestones_completed INT DEFAULT 0,
    total_milestones INT DEFAULT 0,
    
    -- Quality metrics
    code_quality_score DECIMAL(3,1), -- 0.0 to 10.0
    client_satisfaction_score DECIMAL(3,1), -- 0.0 to 10.0
    performance_score DECIMAL(3,1), -- 0.0 to 10.0
    
    -- Metadata
    is_featured BOOLEAN DEFAULT FALSE,
    is_public BOOLEAN DEFAULT FALSE,
    tags JSON,
    custom_fields JSON,
    notes LONGTEXT,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (client_id) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (project_manager_id) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (lead_developer_id) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_projects_status (status),
    INDEX idx_projects_client (client_id),
    INDEX idx_projects_category (category),
    INDEX idx_projects_priority (priority),
    INDEX idx_projects_dates (start_date, deadline),
    INDEX idx_projects_featured (is_featured),
    FULLTEXT idx_projects_search (title, description)
);

-- Project team assignments
CREATE TABLE project_team (
    id SERIAL PRIMARY KEY,
    project_id INT NOT NULL,
    user_id INT NOT NULL,
    role ENUM('project_manager', 'lead_developer', 'developer', 'designer', 'qa_tester', 'consultant') NOT NULL,
    hourly_rate DECIMAL(8,2),
    hours_allocated INT,
    hours_worked INT DEFAULT 0,
    start_date DATE,
    end_date DATE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY unique_project_user_role (project_id, user_id, role),
    INDEX idx_team_project (project_id),
    INDEX idx_team_user (user_id)
);

-- Tasks and milestones
CREATE TABLE tasks (
    id SERIAL PRIMARY KEY,
    project_id INT NOT NULL,
    parent_task_id INT NULL, -- For sub-tasks
    title VARCHAR(200) NOT NULL,
    description TEXT,
    detailed_specs LONGTEXT,
    
    -- Assignment
    assigned_to INT,
    created_by INT,
    
    -- Classification
    task_type ENUM('feature', 'bug_fix', 'optimization', 'testing', 'documentation', 'deployment') DEFAULT 'feature',
    status ENUM('todo', 'in_progress', 'code_review', 'testing', 'blocked', 'completed', 'cancelled') DEFAULT 'todo',
    priority ENUM('low', 'medium', 'high', 'urgent') DEFAULT 'medium',
    
    -- Time tracking
    estimated_hours DECIMAL(5,2),
    actual_hours DECIMAL(5,2) DEFAULT 0,
    due_date DATE,
    started_at TIMESTAMP NULL,
    completed_at TIMESTAMP NULL,
    
    -- Technical details
    acceptance_criteria TEXT,
    technical_notes TEXT,
    branch_name VARCHAR(100),
    commit_hash VARCHAR(40),
    pull_request_url VARCHAR(255),
    
    -- Progress
    completion_percentage INT DEFAULT 0 CHECK (completion_percentage >= 0 AND completion_percentage <= 100),
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (parent_task_id) REFERENCES tasks(id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_to) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_tasks_project (project_id),
    INDEX idx_tasks_assigned (assigned_to),
    INDEX idx_tasks_status (status),
    INDEX idx_tasks_priority (priority),
    INDEX idx_tasks_due_date (due_date),
    FULLTEXT idx_tasks_search (title, description)
);

-- Services and packages
CREATE TABLE services (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE,
    short_description VARCHAR(255),
    detailed_description LONGTEXT,
    category ENUM('development', 'design', 'ai', 'blockchain', 'cloud', 'consulting', 'maintenance') DEFAULT 'development',
    
    -- Pricing
    base_price DECIMAL(10,2),
    price_type ENUM('fixed', 'hourly', 'monthly', 'custom') DEFAULT 'fixed',
    price_range_min DECIMAL(10,2),
    price_range_max DECIMAL(10,2),
    
    -- Features and deliverables
    features JSON,
    deliverables JSON,
    timeline_weeks INT,
    
    -- Technical requirements
    required_technologies JSON,
    optional_technologies JSON,
    complexity_level ENUM('basic', 'intermediate', 'advanced', 'expert') DEFAULT 'intermediate',
    
    -- Display and marketing
    icon_class VARCHAR(50),
    color_scheme VARCHAR(7), -- Hex color
    is_popular BOOLEAN DEFAULT FALSE,
    is_featured BOOLEAN DEFAULT FALSE,
    display_order INT DEFAULT 0,
    
    -- Availability
    is_active BOOLEAN DEFAULT TRUE,
    available_from DATE,
    available_until DATE,
    
    -- SEO
    meta_title VARCHAR(200),
    meta_description VARCHAR(300),
    keywords JSON,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_services_category (category),
    INDEX idx_services_active (is_active),
    INDEX idx_services_featured (is_featured),
    INDEX idx_services_order (display_order),
    FULLTEXT idx_services_search (name, short_description, detailed_description)
);

-- Contact messages with advanced tracking
CREATE TABLE contact_messages (
    id SERIAL PRIMARY KEY,
    
    -- Contact info
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    company VARCHAR(100),
    
    -- Message details
    subject VARCHAR(200),
    message LONGTEXT NOT NULL,
    service_type VARCHAR(50),
    budget_range ENUM('under_5k', '5k_15k', '15k_50k', '50k_plus', 'custom'),
    timeline ENUM('asap', '1_month', '3_months', '6_months', 'flexible'),
    
    -- Classification
    message_type ENUM('inquiry', 'quote_request', 'support', 'partnership', 'feedback') DEFAULT 'inquiry',
    priority ENUM('low', 'normal', 'high', 'urgent') DEFAULT 'normal',
    status ENUM('new', 'read', 'in_progress', 'responded', 'qualified', 'converted', 'closed', 'spam') DEFAULT 'new',
    
    -- Assignment and tracking
    assigned_to INT,
    lead_score INT DEFAULT 0 CHECK (lead_score >= 0 AND lead_score <= 100),
    conversion_probability DECIMAL(5,2) DEFAULT 0,
    
    -- Technical tracking
    ip_address VARCHAR(45),
    user_agent TEXT,
    referrer_url VARCHAR(255),
    utm_source VARCHAR(100),
    utm_medium VARCHAR(100),
    utm_campaign VARCHAR(100),
    page_url VARCHAR(255),
    session_id VARCHAR(100),
    
    -- Response tracking
    first_response_at TIMESTAMP NULL,
    last_response_at TIMESTAMP NULL,
    response_count INT DEFAULT 0,
    
    -- Follow-up
    follow_up_date DATE,
    next_action VARCHAR(255),
    
    -- Metadata
    tags JSON,
    custom_data JSON,
    internal_notes TEXT,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (assigned_to) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_contact_status (status),
    INDEX idx_contact_priority (priority),
    INDEX idx_contact_email (email),
    INDEX idx_contact_assigned (assigned_to),
    INDEX idx_contact_created (created_at),
    INDEX idx_contact_lead_score (lead_score),
    FULLTEXT idx_contact_search (name, email, company, subject, message)
);

-- Testimonials and reviews
CREATE TABLE testimonials (
    id SERIAL PRIMARY KEY,
    
    -- Client information
    client_name VARCHAR(100) NOT NULL,
    client_title VARCHAR(100),
    client_company VARCHAR(100),
    client_email VARCHAR(100),
    client_avatar_url VARCHAR(255),
    
    -- Project reference
    project_id INT,
    service_id INT,
    
    -- Testimonial content
    testimonial_text LONGTEXT NOT NULL,
    testimonial_video_url VARCHAR(255),
    rating INT CHECK (rating >= 1 AND rating <= 5),
    
    -- Categories
    category ENUM('general', 'technical', 'communication', 'timeline', 'value') DEFAULT 'general',
    
    -- Display settings
    is_featured BOOLEAN DEFAULT FALSE,
    is_published BOOLEAN DEFAULT FALSE,
    display_order INT DEFAULT 0,
    
    -- Verification
    is_verified BOOLEAN DEFAULT FALSE,
    verified_at TIMESTAMP NULL,
    verified_by INT,
    
    -- SEO and social
    seo_title VARCHAR(200),
    social_media_approved BOOLEAN DEFAULT FALSE,
    
    -- Metadata
    language VARCHAR(10) DEFAULT 'en',
    location VARCHAR(100),
    industry VARCHAR(100),
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL,
    FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE SET NULL,
    FOREIGN KEY (verified_by) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_testimonials_published (is_published),
    INDEX idx_testimonials_featured (is_featured),
    INDEX idx_testimonials_rating (rating),
    INDEX idx_testimonials_project (project_id),
    INDEX idx_testimonials_verified (is_verified),
    FULLTEXT idx_testimonials_search (client_name, client_company, testimonial_text)
);

-- Blog posts and content
CREATE TABLE blog_posts (
    id SERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    slug VARCHAR(200) UNIQUE,
    excerpt TEXT,
    content LONGTEXT,
    featured_image_url VARCHAR(255),
    
    -- Author and editing
    author_id INT NOT NULL,
    editor_id INT,
    
    -- Publication
    status ENUM('draft', 'review', 'scheduled', 'published', 'archived') DEFAULT 'draft',
    published_at TIMESTAMP NULL,
    scheduled_for TIMESTAMP NULL,
    
    -- Categories and tags
    category ENUM('tutorial', 'case_study', 'industry_news', 'company_update', 'technical_insight') DEFAULT 'technical_insight',
    tags JSON,
    
    -- SEO
    meta_title VARCHAR(200),
    meta_description VARCHAR(300),
    keywords JSON,
    canonical_url VARCHAR(255),
    
    -- Social media
    social_title VARCHAR(200),
    social_description VARCHAR(300),
    social_image_url VARCHAR(255),
    
    -- Analytics
    view_count INT DEFAULT 0,
    like_count INT DEFAULT 0,
    share_count INT DEFAULT 0,
    avg_reading_time INT, -- in seconds
    
    -- Content features
    is_featured BOOLEAN DEFAULT FALSE,
    reading_time INT, -- estimated reading time in minutes
    difficulty_level ENUM('beginner', 'intermediate', 'advanced', 'expert') DEFAULT 'intermediate',
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (author_id) REFERENCES users(id) ON DELETE RESTRICT,
    FOREIGN KEY (editor_id) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_blog_status (status),
    INDEX idx_blog_published (published_at),
    INDEX idx_blog_author (author_id),
    INDEX idx_blog_category (category),
    INDEX idx_blog_featured (is_featured),
    FULLTEXT idx_blog_search (title, excerpt, content)
);

-- Time tracking for projects
CREATE TABLE time_entries (
    id SERIAL PRIMARY KEY,
    project_id INT NOT NULL,
    task_id INT,
    user_id INT NOT NULL,
    
    -- Time details
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP,
    duration_minutes INT,
    
    -- Description and categorization
    description TEXT,
    activity_type ENUM('development', 'design', 'testing', 'meeting', 'research', 'documentation', 'deployment') DEFAULT 'development',
    
    -- Billing
    hourly_rate DECIMAL(8,2),
    is_billable BOOLEAN DEFAULT TRUE,
    is_invoiced BOOLEAN DEFAULT FALSE,
    
    -- Metadata
    location VARCHAR(100),
    device_info VARCHAR(255),
    notes TEXT,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE SET NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    
    INDEX idx_time_project (project_id),
    INDEX idx_time_user (user_id),
    INDEX idx_time_billable (is_billable),
    INDEX idx_time_date (start_time)
);

-- Invoices and billing
CREATE TABLE invoices (
    id SERIAL PRIMARY KEY,
    invoice_number VARCHAR(50) UNIQUE NOT NULL,
    project_id INT,
    client_id INT NOT NULL,
    
    -- Invoice details
    title VARCHAR(200),
    description TEXT,
    
    -- Financial
    subtotal DECIMAL(12,2) NOT NULL,
    tax_rate DECIMAL(5,2) DEFAULT 0,
    tax_amount DECIMAL(12,2) DEFAULT 0,
    discount_amount DECIMAL(12,2) DEFAULT 0,
    total_amount DECIMAL(12,2) NOT NULL,
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Status and dates
    status ENUM('draft', 'sent', 'viewed', 'partial_payment', 'paid', 'overdue', 'cancelled') DEFAULT 'draft',
    issue_date DATE NOT NULL,
    due_date DATE NOT NULL,
    paid_date DATE,
    
    -- Payment details
    payment_method VARCHAR(50),
    payment_reference VARCHAR(100),
    payment_notes TEXT,
    
    -- Invoice settings
    invoice_template VARCHAR(50) DEFAULT 'default',
    payment_terms INT DEFAULT 30, -- days
    late_fee_percentage DECIMAL(5,2) DEFAULT 0,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL,
    FOREIGN KEY (client_id) REFERENCES users(id) ON DELETE RESTRICT,
    
    INDEX idx_invoices_client (client_id),
    INDEX idx_invoices_project (project_id),
    INDEX idx_invoices_status (status),
    INDEX idx_invoices_due_date (due_date)
);

-- Invoice line items
CREATE TABLE invoice_items (
    id SERIAL PRIMARY KEY,
    invoice_id INT NOT NULL,
    
    description VARCHAR(255) NOT NULL,
    quantity DECIMAL(8,2) DEFAULT 1,
    unit_price DECIMAL(10,2) NOT NULL,
    total_price DECIMAL(12,2) NOT NULL,
    
    -- References
    task_id INT,
    time_entry_id INT,
    service_id INT,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (invoice_id) REFERENCES invoices(id) ON DELETE CASCADE,
    FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE SET NULL,
    FOREIGN KEY (time_entry_id) REFERENCES time_entries(id) ON DELETE SET NULL,
    FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE SET NULL,
    
    INDEX idx_invoice_items_invoice (invoice_id)
);

-- Analytics and tracking
CREATE TABLE analytics_events (
    id SERIAL PRIMARY KEY,
    
    -- Event details
    event_type VARCHAR(100) NOT NULL,
    event_category VARCHAR(50),
    event_action VARCHAR(100),
    event_label VARCHAR(255),
    event_value DECIMAL(10,2),
    
    -- Session and user
    session_id VARCHAR(100),
    user_id INT,
    visitor_id VARCHAR(100), -- For anonymous tracking
    
    -- Technical details
    page_url VARCHAR(500),
    referrer_url VARCHAR(500),
    ip_address VARCHAR(45),
    user_agent TEXT,
    device_type ENUM('desktop', 'mobile', 'tablet', 'unknown') DEFAULT 'unknown',
    browser VARCHAR(50),
    operating_system VARCHAR(50),
    screen_resolution VARCHAR(20),
    
    -- Geographic
    country VARCHAR(2),
    region VARCHAR(100),
    city VARCHAR(100),
    
    -- Marketing
    utm_source VARCHAR(100),
    utm_medium VARCHAR(100),
    utm_campaign VARCHAR(100),
    utm_term VARCHAR(100),
    utm_content VARCHAR(100),
    
    -- Custom data
    custom_properties JSON,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_analytics_event_type (event_type),
    INDEX idx_analytics_session (session_id),
    INDEX idx_analytics_user (user_id),
    INDEX idx_analytics_date (created_at),
    INDEX idx_analytics_page (page_url),
    INDEX idx_analytics_campaign (utm_campaign)
);

-- File uploads and attachments
CREATE TABLE file_uploads (
    id SERIAL PRIMARY KEY,
    
    -- File details
    original_filename VARCHAR(255) NOT NULL,
    stored_filename VARCHAR(255) NOT NULL,
    file_path VARCHAR(500) NOT NULL,
    mime_type VARCHAR(100),
    file_size BIGINT,
    file_hash VARCHAR(64), -- SHA-256 hash
    
    -- Classification
    file_type ENUM('image', 'document', 'video', 'audio', 'archive', 'code', 'other') DEFAULT 'other',
    category VARCHAR(50),
    
    -- Associations
    uploaded_by INT,
    project_id INT,
    task_id INT,
    contact_message_id INT,
    
    -- Processing
    is_processed BOOLEAN DEFAULT FALSE,
    thumbnail_path VARCHAR(500),
    metadata JSON,
    
    -- Security and access
    is_public BOOLEAN DEFAULT FALSE,
    access_token VARCHAR(100),
    download_count INT DEFAULT 0,
    
    -- Cleanup
    expires_at TIMESTAMP NULL,
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at TIMESTAMP NULL,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (uploaded_by) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE,
    FOREIGN KEY (contact_message_id) REFERENCES contact_messages(id) ON DELETE CASCADE,
    
    INDEX idx_files_uploader (uploaded_by),
    INDEX idx_files_project (project_id),
    INDEX idx_files_type (file_type),
    INDEX idx_files_hash (file_hash),
    INDEX idx_files_public (is_public)
);

-- ===============================================
-- Sample Data Insertion
-- ===============================================

-- Insert sample users
INSERT INTO users (username, email, password_hash, first_name, last_name, role, skills, hourly_rate) VALUES
('admin', 'admin@madmedia.dev', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj7VFgOqoHU6', 'Alex', 'Quantum', 'admin', '["Leadership", "Strategy", "Full-Stack"]', 200.00),
('sarah_neural', 'sarah@madmedia.dev', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj7VFgOqoHU6', 'Sarah', 'Neural', 'developer', '["Machine Learning", "Python", "TensorFlow", "PyTorch"]', 180.00),
('mike_cloud', 'mike@madmedia.dev', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj7VFgOqoHU6', 'Mike', 'Cloud', 'developer', '["DevOps", "AWS", "Kubernetes", "Docker"]', 160.00),
('client_demo', 'client@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj7VFgOqoHU6', 'Demo', 'Client', 'client', NULL, NULL);

-- Insert comprehensive services
INSERT INTO services (name, slug, short_description, detailed_description, category, base_price, features, deliverables, timeline_weeks, icon_class, is_popular, is_featured, display_order) VALUES
('Elite Web Development', 'elite-web-dev', 'Cutting-edge web applications with modern frameworks', 'Full-stack web development using React, Next.js, Vue.js, and Node.js with advanced features like real-time capabilities, progressive web app functionality, and AI integration.', 'development', 5000.00, 
'["Progressive Web Apps", "Server-Side Rendering", "Real-time Features", "AI Integration", "Advanced Analytics", "Mobile-First Design"]',
'["Responsive Website", "Admin Dashboard", "API Documentation", "SEO Optimization", "Performance Report", "Training Materials"]', 
8, 'fas fa-code', TRUE, TRUE, 1),

('AI-Powered Mobile Apps', 'ai-mobile-apps', 'Intelligent mobile applications with machine learning', 'Native and cross-platform mobile applications enhanced with artificial intelligence, computer vision, natural language processing, and predictive analytics.', 'development', 12000.00,
'["Cross-Platform Development", "AI/ML Integration", "Computer Vision", "NLP Capabilities", "Offline-First Architecture", "Advanced Security"]',
'["iOS App", "Android App", "Backend API", "AI Models", "App Store Submission", "User Analytics Dashboard"]',
12, 'fas fa-mobile-alt', TRUE, TRUE, 2),

('Blockchain Solutions', 'blockchain-dev', 'Decentralized applications and smart contracts', 'Enterprise-grade blockchain development including DeFi protocols, NFT platforms, smart contracts, and Web3 integrations with advanced security auditing.', 'blockchain', 15000.00,
'["Smart Contracts", "DeFi Protocols", "NFT Platforms", "Web3 Integration", "Security Auditing", "Token Economics"]',
'["Smart Contracts", "DApp Frontend", "Whitepaper", "Security Audit", "Deployment Guide", "Token Distribution"]',
16, 'fas fa-link', FALSE, TRUE, 3),

('Cloud Infrastructure', 'cloud-infrastructure', 'Scalable cloud solutions and DevOps automation', 'Complete cloud infrastructure setup with Kubernetes, microservices architecture, CI/CD pipelines, monitoring, and auto-scaling capabilities.', 'cloud', 8000.00,
'["Kubernetes Orchestration", "Microservices Architecture", "CI/CD Pipelines", "Auto-scaling", "Monitoring & Alerting", "Security Hardening"]',
'["Cloud Architecture", "Deployment Pipeline", "Monitoring Dashboard", "Documentation", "Training Sessions", "24/7 Support"]',
10, 'fas fa-cloud', TRUE, FALSE, 4),

('AI Consulting & Strategy', 'ai-consulting', 'Strategic AI implementation and consultation', 'Comprehensive AI strategy development, feasibility analysis, technology roadmaps, and implementation planning for enterprise AI transformation.', 'consulting', 3000.00,
'["AI Strategy Development", "Feasibility Analysis", "Technology Roadmap", "ROI Assessment", "Team Training", "Implementation Planning"]',
'["AI Strategy Document", "Technology Roadmap", "Implementation Plan", "ROI Analysis", "Training Materials", "Ongoing Support"]',
6, 'fas fa-brain', FALSE, FALSE, 5),

('Elite UI/UX Design', 'elite-design', 'Premium user experience and interface design', 'World-class UI/UX design with user research, prototyping, design systems, and usability testing for exceptional user experiences.', 'design', 4000.00,
'["User Research", "Wireframing & Prototyping", "Design Systems", "Usability Testing", "Accessibility Compliance", "Brand Integration"]',
'["Design System", "High-Fidelity Mockups", "Interactive Prototypes", "User Journey Maps", "Style Guide", "Usability Report"]',
8, 'fas fa-palette', TRUE, FALSE, 6);

-- Insert sample projects
INSERT INTO projects (title, slug, description, client_id, lead_developer_id, technology_stack, status, category, estimated_budget, start_date, deadline, progress_percentage, is_featured) VALUES
('QuantumCommerce Elite', 'quantum-commerce', 'Next-generation AI-powered e-commerce platform with advanced recommendation engine and real-time analytics', 4, 1, 
'{"frontend": ["React", "Next.js", "TypeScript", "Tailwind CSS"], "backend": ["Node.js", "Express", "GraphQL", "PostgreSQL"], "ai": ["TensorFlow", "Python", "Scikit-learn"], "infrastructure": ["AWS", "Docker", "Kubernetes"]}', 
'completed', 'web', 25000.00, '2023-06-01', '2023-09-15', 100, TRUE),

('NeuralHealth Mobile', 'neural-health', 'AI-powered healthcare diagnostics mobile application with computer vision capabilities', 4, 2,
'{"mobile": ["React Native", "TypeScript"], "ai": ["Python", "PyTorch", "OpenCV"], "backend": ["Flask", "PostgreSQL", "Redis"], "cloud": ["AWS", "Docker"]}',
'development', 'mobile', 18000.00, '2024-01-15', '2024-04-30', 65, TRUE),

('CryptoVault DeFi', 'crypto-vault', 'Advanced decentralized finance platform with yield farming and liquidity mining', 4, 1,
'{"blockchain": ["Solidity", "Web3.js", "Ethereum"], "frontend": ["React", "TypeScript", "Web3-React"], "backend": ["Node.js", "Express", "MongoDB"]}',
'testing', 'blockchain', 35000.00, '2023-10-01', '2024-02-29', 85, TRUE);

-- Insert sample testimonials
INSERT INTO testimonials (client_name, client_title, client_company, client_email, project_id, testimonial_text, rating, category, is_published, is_featured, is_verified) VALUES
('John Smith', 'CTO', 'TechCorp Inc.', 'john@techcorp.com', 1, 'MADMEDIA delivered an extraordinary e-commerce platform that transformed our business. The AI-powered recommendations increased our conversion rate by 300% and the real-time analytics give us insights we never had before. Truly elite work!', 5, 'technical', TRUE, TRUE, TRUE),

('Sarah Wilson', 'Founder', 'HealthTech Innovations', 'sarah@healthtech.com', 2, 'The mobile app development exceeded all expectations. The AI diagnostics feature is incredibly accurate and the user interface is intuitive. MADMEDIA''s attention to detail and technical expertise is unmatched.', 5, 'technical', TRUE, TRUE, TRUE),

('Michael Chang', 'Blockchain Lead', 'DeFi Ventures', 'michael@defiventures.com', 3, 'Working with MADMEDIA on our DeFi platform was exceptional. Their deep understanding of blockchain technology and smart contract security gave us complete confidence. The platform handles millions in transactions flawlessly.', 5, 'technical', TRUE, FALSE, TRUE);

-- Insert sample blog posts
INSERT INTO blog_posts (title, slug, excerpt, content, author_id, status, published_at, category, tags, reading_time, is_featured) VALUES
('The Future of AI in Web Development', 'future-ai-web-development', 'Exploring how artificial intelligence is revolutionizing web development practices', 'Artificial intelligence is fundamentally changing how we approach web development...', 1, 'published', '2024-01-15 10:00:00', 'technical_insight', '["AI", "Web Development", "Machine Learning", "Innovation"]', 8, TRUE),

('Building Scalable Microservices with Kubernetes', 'scalable-microservices-kubernetes', 'A comprehensive guide to designing and deploying microservices architecture', 'Microservices architecture has become the gold standard for building scalable applications...', 3, 'published', '2024-01-10 14:30:00', 'tutorial', '["Kubernetes", "Microservices", "DevOps", "Cloud"]', 12, FALSE);

-- ===============================================
-- Advanced Views for Complex Queries
-- ===============================================

-- Project dashboard view
CREATE VIEW project_dashboard AS
SELECT 
    p.id,
    p.title,
    p.status,
    p.priority,
    p.category,
    p.progress_percentage,
    p.estimated_budget,
    p.deadline,
    CONCAT(c.first_name, ' ', c.last_name) as client_name,
    c.email as client_email,
    CONCAT(d.first_name, ' ', d.last_name) as developer_name,
    COUNT(DISTINCT t.id) as total_tasks,
    COUNT(DISTINCT CASE WHEN t.status = 'completed' THEN t.id END) as completed_tasks,
    SUM(DISTINCT te.duration_minutes) as total_hours_worked,
    p.created_at,
    DATEDIFF(p.deadline, CURDATE()) as days_until_deadline
FROM projects p
LEFT JOIN users c ON p.client_id = c.id
LEFT JOIN users d ON p.lead_developer_id = d.id
LEFT JOIN tasks t ON p.id = t.project_id
LEFT JOIN time_entries te ON p.id = te.project_id
GROUP BY p.id;

-- Revenue analytics view
CREATE VIEW revenue_analytics AS
SELECT 
    DATE_FORMAT(i.issue_date, '%Y-%m') as month,
    COUNT(i.id) as invoice_count,
    SUM(i.total_amount) as total_revenue,
    AVG(i.total_amount) as avg_invoice_amount,
    COUNT(CASE WHEN i.status = 'paid' THEN 1 END) as paid_invoices,
    SUM(CASE WHEN i.status = 'paid' THEN i.total_amount ELSE 0 END) as paid_revenue,
    COUNT(CASE WHEN i.status = 'overdue' THEN 1 END) as overdue_invoices
FROM invoices i
WHERE i.issue_date >= DATE_SUB(CURDATE(), INTERVAL 12 MONTH)
GROUP BY DATE_FORMAT(i.issue_date, '%Y-%m')
ORDER BY month DESC;

-- Client satisfaction view
CREATE VIEW client_satisfaction AS
SELECT 
    CONCAT(u.first_name, ' ', u.last_name) as client_name,
    u.company,
    COUNT(DISTINCT p.id) as total_projects,
    COUNT(DISTINCT CASE WHEN p.status = 'completed' THEN p.id END) as completed_projects,
    AVG(t.rating) as avg_rating,
    COUNT(t.id) as testimonial_count,
    MAX(p.created_at) as last_project_date
FROM users u
LEFT JOIN projects p ON u.id = p.client_id
LEFT JOIN testimonials t ON u.id = (SELECT client_id FROM projects WHERE id = t.project_id)
WHERE u.role = 'client'
GROUP BY u.id
HAVING total_projects > 0;

-- Team performance view
CREATE VIEW team_performance AS
SELECT 
    CONCAT(u.first_name, ' ', u.last_name) as developer_name,
    u.role,
    COUNT(DISTINCT p.id) as active_projects,
    COUNT(DISTINCT t.id) as assigned_tasks,
    COUNT(DISTINCT CASE WHEN t.status = 'completed' THEN t.id END) as completed_tasks,
    SUM(te.duration_minutes) / 60 as total_hours_worked,
    AVG(p.client_satisfaction_score) as avg_client_satisfaction,
    u.hourly_rate
FROM users u
LEFT JOIN projects p ON u.id = p.lead_developer_id OR u.id IN (SELECT user_id FROM project_team WHERE project_id = p.id)
LEFT JOIN tasks t ON u.id = t.assigned_to
LEFT JOIN time_entries te ON u.id = te.user_id
WHERE u.role IN ('developer', 'project_manager')
GROUP BY u.id;

-- ===============================================
-- Stored Procedures for Complex Operations
-- ===============================================

DELIMITER //

-- Calculate project health score
CREATE PROCEDURE CalculateProjectHealth(IN project_id INT)
BEGIN
    DECLARE health_score DECIMAL(5,2) DEFAULT 0;
    DECLARE timeline_score DECIMAL(5,2) DEFAULT 0;
    DECLARE budget_score DECIMAL(5,2) DEFAULT 0;
    DECLARE quality_score DECIMAL(5,2) DEFAULT 0;
    
    -- Timeline analysis
    SELECT 
        CASE 
            WHEN DATEDIFF(deadline, CURDATE()) > 30 THEN 100
            WHEN DATEDIFF(deadline, CURDATE()) > 7 THEN 75
            WHEN DATEDIFF(deadline, CURDATE()) > 0 THEN 50
            ELSE 25
        END INTO timeline_score
    FROM projects WHERE id = project_id;
    
    -- Budget analysis
    SELECT 
        CASE 
            WHEN actual_budget IS NULL OR actual_budget <= estimated_budget * 0.9 THEN 100
            WHEN actual_budget <= estimated_budget THEN 75
            WHEN actual_budget <= estimated_budget * 1.1 THEN 50
            ELSE 25
        END INTO budget_score
    FROM projects WHERE id = project_id;
    
    -- Quality analysis (based on code quality, client satisfaction, performance)
    SELECT 
        (COALESCE(code_quality_score, 8) * 10 + 
         COALESCE(client_satisfaction_score, 8) * 10 + 
         COALESCE(performance_score, 8) * 10) / 3 INTO quality_score
    FROM projects WHERE id = project_id;
    
    -- Calculate overall health
    SET health_score = (timeline_score + budget_score + quality_score) / 3;
    
    -- Update project with health score
    UPDATE projects 
    SET custom_fields = JSON_SET(COALESCE(custom_fields, '{}'), '$.health_score', health_score)
    WHERE id = project_id;
    
    SELECT health_score as project_health;
END //

-- Generate comprehensive project report
CREATE PROCEDURE GenerateProjectReport(IN project_id INT)
BEGIN
    SELECT 
        p.*,
        CONCAT(c.first_name, ' ', c.last_name) as client_name,
        CONCAT(d.first_name, ' ', d.last_name) as developer_name,
        COUNT(DISTINCT t.id) as total_tasks,
        COUNT(DISTINCT CASE WHEN t.status = 'completed' THEN t.id END) as completed_tasks,
        SUM(te.duration_minutes) / 60 as total_hours,
        AVG(test.rating) as avg_rating
    FROM projects p
    LEFT JOIN users c ON p.client_id = c.id
    LEFT JOIN users d ON p.lead_developer_id = d.id
    LEFT JOIN tasks t ON p.id = t.project_id
    LEFT JOIN time_entries te ON p.id = te.project_id
    LEFT JOIN testimonials test ON p.id = test.project_id
    WHERE p.id = project_id
    GROUP BY p.id;
END //

DELIMITER ;

-- ===============================================
-- Triggers for Automated Operations
-- ===============================================

-- Update project progress when tasks are completed
DELIMITER //
CREATE TRIGGER update_project_progress
    AFTER UPDATE ON tasks
    FOR EACH ROW
BEGIN
    IF NEW.status = 'completed' AND OLD.status != 'completed' THEN
        UPDATE projects 
        SET progress_percentage = (
            SELECT ROUND((COUNT(CASE WHEN status = 'completed' THEN 1 END) * 100.0) / COUNT(*))
            FROM tasks 
            WHERE project_id = NEW.project_id
        )
        WHERE id = NEW.project_id;
    END IF;
END //
DELIMITER ;

-- Log analytics events automatically
DELIMITER //
CREATE TRIGGER log_project_status_change
    AFTER UPDATE ON projects
    FOR EACH ROW
BEGIN
    IF NEW.status != OLD.status THEN
        INSERT INTO analytics_events (event_type, event_category, event_action, custom_properties)
        VALUES ('project_status_change', 'project', 'status_update', 
                JSON_OBJECT('project_id', NEW.id, 'old_status', OLD.status, 'new_status', NEW.status));
    END IF;
END //
DELIMITER ;

-- ===============================================
-- Performance Optimization Indexes
-- ===============================================

-- Composite indexes for common queries
CREATE INDEX idx_projects_status_priority ON projects(status, priority);
CREATE INDEX idx_projects_client_status ON projects(client_id, status);
CREATE INDEX idx_projects_developer_status ON projects(lead_developer_id, status);
CREATE INDEX idx_tasks_project_status ON tasks(project_id, status);
CREATE INDEX idx_tasks_assigned_status ON tasks(assigned_to, status);
CREATE INDEX idx_time_entries_project_date ON time_entries(project_id, start_time);
CREATE INDEX idx_analytics_type_date ON analytics_events(event_type, created_at);
CREATE INDEX idx_contact_status_priority ON contact_messages(status, priority);

-- ===============================================
-- Sample Analytics Data
-- ===============================================

INSERT INTO analytics_events (event_type, event_category, event_action, session_id, page_url, custom_properties) VALUES
('page_view', 'navigation', 'home_visit', 'sess_001', '/', '{"duration": 45, "scroll_depth": 80}'),
('page_view', 'navigation', 'services_visit', 'sess_001', '/services', '{"duration": 120, "service_interest": "web"}'),
('contact_form', 'engagement', 'form_submit', 'sess_002', '/contact', '{"service_type": "ai", "budget_range": "15k_50k"}'),
('project_inquiry', 'business', 'new_lead', 'sess_003', '/portfolio', '{"interested_project": "QuantumCommerce", "budget": 20000}');

-- ===============================================
-- Database Maintenance Procedures
-- ===============================================

DELIMITER //

-- Clean up old analytics data
CREATE PROCEDURE CleanupOldAnalytics()
BEGIN
    DELETE FROM analytics_events 
    WHERE created_at < DATE_SUB(NOW(), INTERVAL 1 YEAR);
    
    SELECT ROW_COUNT() as deleted_records;
END //

-- Archive completed projects
CREATE PROCEDURE ArchiveCompletedProjects()
BEGIN
    CREATE TABLE IF NOT EXISTS projects_archive LIKE projects;
    
    INSERT INTO projects_archive 
    SELECT * FROM projects 
    WHERE status = 'completed' 
    AND completed_at < DATE_SUB(NOW(), INTERVAL 2 YEAR);
    
    SELECT ROW_COUNT() as archived_projects;
END //

-- Generate monthly business report
CREATE PROCEDURE GenerateMonthlyReport(IN report_month DATE)
BEGIN
    SELECT 
        'Projects' as metric_type,
        COUNT(*) as total_count,
        COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed_count,
        AVG(progress_percentage) as avg_progress
    FROM projects 
    WHERE DATE_FORMAT(created_at, '%Y-%m') = DATE_FORMAT(report_month, '%Y-%m')
    
    UNION ALL
    
    SELECT 
        'Revenue' as metric_type,
        COUNT(*) as total_invoices,
        SUM(CASE WHEN status = 'paid' THEN total_amount ELSE 0 END) as total_revenue,
        AVG(total_amount) as avg_invoice_amount
    FROM invoices 
    WHERE DATE_FORMAT(issue_date, '%Y-%m') = DATE_FORMAT(report_month, '%Y-%m');
END //

DELIMITER ;

-- ===============================================
-- Final Setup Commands
-- ===============================================

-- Optimize tables
OPTIMIZE TABLE users, projects, tasks, contact_messages, services, testimonials, analytics_events;

-- Update statistics
ANALYZE TABLE users, projects, tasks, contact_messages, services, testimonials, analytics_events;

-- Grant permissions (adjust for your setup)
-- GRANT ALL PRIVILEGES ON madmedia_dev.* TO 'madmedia_user'@'localhost' IDENTIFIED BY 'secure_password_2024';
-- FLUSH PRIVILEGES;

-- Enable event scheduler for automated tasks
-- SET GLOBAL event_scheduler = ON;

-- Create automated cleanup event
-- CREATE EVENT cleanup_old_data
-- ON SCHEDULE EVERY 1 WEEK
-- DO CALL CleanupOldAnalytics();

SELECT 'MADMEDIA DEVELOPING Database Setup Complete!' as status;
