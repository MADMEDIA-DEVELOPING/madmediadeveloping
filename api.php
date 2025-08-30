<?php
/**
 * MADMEDIA DEVELOPING - Advanced PHP API
 * High-performance RESTful API with advanced features
 */

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');

// Handle preflight requests
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

// Error reporting for development
error_reporting(E_ALL);
ini_set('display_errors', 1);

// Database configuration
class DatabaseManager {
    private $host = 'localhost';
    private $db_name = 'madmedia_dev';
    private $username = 'root';
    private $password = '';
    private $conn;

    public function connect() {
        if ($this->conn === null) {
            try {
                $dsn = "mysql:host={$this->host};dbname={$this->db_name};charset=utf8mb4";
                $this->conn = new PDO($dsn, $this->username, $this->password, [
                    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                    PDO::ATTR_EMULATE_PREPARES => false
                ]);
            } catch(PDOException $e) {
                $this->sendError('Database connection failed: ' . $e->getMessage(), 500);
            }
        }
        return $this->conn;
    }

    private function sendError($message, $code = 400) {
        http_response_code($code);
        echo json_encode(['error' => $message, 'status' => $code]);
        exit();
    }
}

// Advanced project management
class ProjectManager {
    private $conn;
    private $table = 'projects';

    public function __construct($db) {
        $this->conn = $db;
    }

    public function getAllProjects($filters = []) {
        $query = "SELECT p.*, u.first_name as client_name, u.email as client_email 
                  FROM {$this->table} p 
                  LEFT JOIN users u ON p.client_id = u.id";
        
        $conditions = [];
        $params = [];
        
        if (!empty($filters['status'])) {
            $conditions[] = "p.status = :status";
            $params['status'] = $filters['status'];
        }
        
        if (!empty($filters['priority'])) {
            $conditions[] = "p.priority = :priority";
            $params['priority'] = $filters['priority'];
        }
        
        if (!empty($filters['technology'])) {
            $conditions[] = "p.technology_stack LIKE :technology";
            $params['technology'] = "%{$filters['technology']}%";
        }
        
        if (!empty($conditions)) {
            $query .= " WHERE " . implode(" AND ", $conditions);
        }
        
        $query .= " ORDER BY p.created_at DESC";
        
        if (!empty($filters['limit'])) {
            $query .= " LIMIT :limit";
            $params['limit'] = (int)$filters['limit'];
            
            if (!empty($filters['offset'])) {
                $query .= " OFFSET :offset";
                $params['offset'] = (int)$filters['offset'];
            }
        }
        
        $stmt = $this->conn->prepare($query);
        foreach ($params as $key => $value) {
            $stmt->bindValue(':' . $key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $stmt->execute();
        
        $projects = $stmt->fetchAll();
        
        // Decode JSON fields
        foreach ($projects as &$project) {
            if ($project['technology_stack']) {
                $project['technology_stack'] = json_decode($project['technology_stack'], true);
            }
        }
        
        return $projects;
    }

    public function getProjectById($id) {
        $query = "SELECT p.*, u.first_name as client_name, u.email as client_email,
                         d.first_name as developer_name
                  FROM {$this->table} p 
                  LEFT JOIN users u ON p.client_id = u.id
                  LEFT JOIN users d ON p.developer_id = d.id
                  WHERE p.id = :id";
        
        $stmt = $this->conn->prepare($query);
        $stmt->bindParam(':id', $id, PDO::PARAM_INT);
        $stmt->execute();
        
        $project = $stmt->fetch();
        
        if ($project && $project['technology_stack']) {
            $project['technology_stack'] = json_decode($project['technology_stack'], true);
        }
        
        return $project;
    }

    public function createProject($data) {
        $query = "INSERT INTO {$this->table} 
                  (title, description, client_id, technology_stack, status, priority, budget, start_date, deadline) 
                  VALUES (:title, :description, :client_id, :technology_stack, :status, :priority, :budget, :start_date, :deadline)";
        
        $stmt = $this->conn->prepare($query);
        
        $params = [
            'title' => $data['title'],
            'description' => $data['description'] ?? '',
            'client_id' => $data['client_id'] ?? null,
            'technology_stack' => json_encode($data['technology_stack'] ?? []),
            'status' => $data['status'] ?? 'planning',
            'priority' => $data['priority'] ?? 'medium',
            'budget' => $data['budget'] ?? null,
            'start_date' => $data['start_date'] ?? null,
            'deadline' => $data['deadline'] ?? null
        ];
        
        foreach ($params as $key => $value) {
            $stmt->bindValue(':' . $key, $value);
        }
        
        if($stmt->execute()) {
            return [
                'success' => true, 
                'project_id' => $this->conn->lastInsertId(),
                'message' => 'Project created successfully'
            ];
        }
        
        return ['success' => false, 'message' => 'Failed to create project'];
    }

    public function updateProject($id, $data) {
        $allowedFields = ['title', 'description', 'status', 'priority', 'budget', 'progress', 'deadline'];
        $updates = [];
        $params = ['id' => $id];
        
        foreach ($allowedFields as $field) {
            if (isset($data[$field])) {
                $updates[] = "{$field} = :{$field}";
                $params[$field] = $data[$field];
            }
        }
        
        if (empty($updates)) {
            return ['success' => false, 'message' => 'No valid fields to update'];
        }
        
        $updates[] = "updated_at = NOW()";
        $query = "UPDATE {$this->table} SET " . implode(', ', $updates) . " WHERE id = :id";
        
        $stmt = $this->conn->prepare($query);
        
        foreach ($params as $key => $value) {
            $stmt->bindValue(':' . $key, $value);
        }
        
        return ['success' => $stmt->execute()];
    }

    public function getProjectStats() {
        $stats = [];
        
        // Total projects
        $stmt = $this->conn->query("SELECT COUNT(*) as total FROM {$this->table}");
        $stats['total_projects'] = $stmt->fetch()['total'];
        
        // Projects by status
        $stmt = $this->conn->query("SELECT status, COUNT(*) as count FROM {$this->table} GROUP BY status");
        $stats['by_status'] = [];
        while ($row = $stmt->fetch()) {
            $stats['by_status'][$row['status']] = $row['count'];
        }
        
        // Average budget
        $stmt = $this->conn->query("SELECT AVG(budget) as avg_budget FROM {$this->table} WHERE budget IS NOT NULL");
        $stats['average_budget'] = round($stmt->fetch()['avg_budget'] ?? 0, 2);
        
        return $stats;
    }
}

// Advanced contact management
class ContactManager {
    private $conn;
    private $table = 'contact_messages';

    public function __construct($db) {
        $this->conn = $db;
    }

    public function saveMessage($data) {
        // Validate and sanitize input
        $data = $this->validateContactData($data);
        
        if (isset($data['error'])) {
            return $data;
        }
        
        $query = "INSERT INTO {$this->table} 
                  (name, email, service_type, subject, message, priority, ip_address, user_agent) 
                  VALUES (:name, :email, :service_type, :subject, :message, :priority, :ip_address, :user_agent)";
        
        $stmt = $this->conn->prepare($query);
        
        $params = [
            'name' => $data['name'],
            'email' => $data['email'],
            'service_type' => $data['service'] ?? 'general',
            'subject' => $data['subject'] ?? 'Website Contact Form',
            'message' => $data['message'],
            'priority' => $this->calculatePriority($data),
            'ip_address' => $_SERVER['REMOTE_ADDR'] ?? null,
            'user_agent' => $_SERVER['HTTP_USER_AGENT'] ?? null
        ];
        
        foreach ($params as $key => $value) {
            $stmt->bindValue(':' . $key, $value);
        }
        
        if($stmt->execute()) {
            $messageId = $this->conn->lastInsertId();
            
            // Log analytics
            $this->logAnalytics('contact_form_submitted', [
                'contact_id' => $messageId,
                'service_type' => $params['service_type'],
                'priority' => $params['priority']
            ]);
            
            return [
                'success' => true, 
                'message_id' => $messageId,
                'message' => 'Contact message saved successfully',
                'estimated_response_time' => '24 hours'
            ];
        }
        
        return ['success' => false, 'message' => 'Failed to save contact message'];
    }

    private function validateContactData($data) {
        $errors = [];
        
        // Required fields
        if (empty($data['name'])) $errors[] = 'Name is required';
        if (empty($data['email'])) $errors[] = 'Email is required';
        if (empty($data['message'])) $errors[] = 'Message is required';
        
        // Email validation
        if (!empty($data['email']) && !filter_var($data['email'], FILTER_VALIDATE_EMAIL)) {
            $errors[] = 'Invalid email format';
        }
        
        // Message length validation
        if (!empty($data['message']) && strlen($data['message']) < 10) {
            $errors[] = 'Message must be at least 10 characters long';
        }
        
        if (!empty($errors)) {
            return ['error' => implode(', ', $errors)];
        }
        
        // Sanitize data
        return [
            'name' => htmlspecialchars(trim($data['name']), ENT_QUOTES, 'UTF-8'),
            'email' => filter_var(trim($data['email']), FILTER_SANITIZE_EMAIL),
            'service' => htmlspecialchars($data['service'] ?? '', ENT_QUOTES, 'UTF-8'),
            'subject' => htmlspecialchars($data['subject'] ?? '', ENT_QUOTES, 'UTF-8'),
            'message' => htmlspecialchars(trim($data['message']), ENT_QUOTES, 'UTF-8')
        ];
    }

    private function calculatePriority($data) {
        $priorityMap = [
            'ai' => 'high',
            'cloud' => 'high',
            'web' => 'medium',
            'mobile' => 'medium'
        ];
        
        return $priorityMap[$data['service'] ?? 'general'] ?? 'normal';
    }

    public function getMessages($filters = []) {
        $query = "SELECT * FROM {$this->table}";
        $conditions = [];
        $params = [];
        
        if (!empty($filters['status'])) {
            $conditions[] = "status = :status";
            $params['status'] = $filters['status'];
        }
        
        if (!empty($filters['priority'])) {
            $conditions[] = "priority = :priority";
            $params['priority'] = $filters['priority'];
        }
        
        if (!empty($conditions)) {
            $query .= " WHERE " . implode(" AND ", $conditions);
        }
        
        $query .= " ORDER BY created_at DESC";
        
        if (!empty($filters['limit'])) {
            $query .= " LIMIT :limit";
            $params['limit'] = (int)$filters['limit'];
        }
        
        $stmt = $this->conn->prepare($query);
        foreach ($params as $key => $value) {
            $stmt->bindValue(':' . $key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $stmt->execute();
        
        return $stmt->fetchAll();
    }

    public function getContactStats() {
        $stats = [];
        
        // Total messages
        $stmt = $this->conn->query("SELECT COUNT(*) as total FROM {$this->table}");
        $stats['total_messages'] = $stmt->fetch()['total'];
        
        // Messages by status
        $stmt = $this->conn->query("SELECT status, COUNT(*) as count FROM {$this->table} GROUP BY status");
        $stats['by_status'] = [];
        while ($row = $stmt->fetch()) {
            $stats['by_status'][$row['status']] = $row['count'];
        }
        
        // Messages by service type
        $stmt = $this->conn->query("SELECT service_type, COUNT(*) as count FROM {$this->table} GROUP BY service_type");
        $stats['by_service'] = [];
        while ($row = $stmt->fetch()) {
            $stats['by_service'][$row['service_type']] = $row['count'];
        }
        
        // Recent activity (last 7 days)
        $stmt = $this->conn->query("SELECT COUNT(*) as count FROM {$this->table} WHERE created_at > DATE_SUB(NOW(), INTERVAL 7 DAY)");
        $stats['recent_activity'] = $stmt->fetch()['count'];
        
        return $stats;
    }

    private function logAnalytics($eventType, $data) {
        try {
            $query = "INSERT INTO analytics (event_type, event_data, ip_address, user_agent, created_at) 
                      VALUES (:event_type, :event_data, :ip_address, :user_agent, NOW())";
            
            $stmt = $this->conn->prepare($query);
            $stmt->execute([
                'event_type' => $eventType,
                'event_data' => json_encode($data),
                'ip_address' => $_SERVER['REMOTE_ADDR'] ?? null,
                'user_agent' => $_SERVER['HTTP_USER_AGENT'] ?? null
            ]);
        } catch (Exception $e) {
            error_log("Analytics logging failed: " . $e->getMessage());
        }
    }
}

// Services management
class ServiceManager {
    private $conn;
    private $table = 'services';

    public function __construct($db) {
        $this->conn = $db;
    }

    public function getAllServices() {
        $query = "SELECT * FROM {$this->table} WHERE is_active = 1 ORDER BY display_order, name";
        $stmt = $this->conn->prepare($query);
        $stmt->execute();
        
        $services = $stmt->fetchAll();
        
        // Decode JSON features
        foreach ($services as &$service) {
            if ($service['features']) {
                $service['features'] = json_decode($service['features'], true);
            }
        }
        
        return $services;
    }

    public function getServiceById($id) {
        $query = "SELECT * FROM {$this->table} WHERE id = :id AND is_active = 1";
        $stmt = $this->conn->prepare($query);
        $stmt->bindParam(':id', $id, PDO::PARAM_INT);
        $stmt->execute();
        
        $service = $stmt->fetch();
        
        if ($service && $service['features']) {
            $service['features'] = json_decode($service['features'], true);
        }
        
        return $service;
    }
}

// Analytics manager
class AnalyticsManager {
    private $conn;

    public function __construct($db) {
        $this->conn = $db;
    }

    public function getOverallStats() {
        $stats = [];
        
        // Project statistics
        $stmt = $this->conn->query("SELECT COUNT(*) as total FROM projects");
        $stats['total_projects'] = $stmt->fetch()['total'];
        
        $stmt = $this->conn->query("SELECT COUNT(*) as completed FROM projects WHERE status = 'completed'");
        $stats['completed_projects'] = $stmt->fetch()['completed'];
        
        // Contact statistics
        $stmt = $this->conn->query("SELECT COUNT(*) as total FROM contact_messages");
        $stats['total_contacts'] = $stmt->fetch()['total'];
        
        // Service statistics
        $stmt = $this->conn->query("SELECT COUNT(*) as total FROM services WHERE is_active = 1");
        $stats['active_services'] = $stmt->fetch()['total'];
        
        // Recent activity
        $stmt = $this->conn->query("SELECT COUNT(*) as count FROM analytics WHERE created_at > DATE_SUB(NOW(), INTERVAL 24 HOUR)");
        $stats['events_24h'] = $stmt->fetch()['count'];
        
        // Success rate calculation
        if ($stats['total_projects'] > 0) {
            $stats['success_rate'] = round(($stats['completed_projects'] / $stats['total_projects']) * 100, 1);
        } else {
            $stats['success_rate'] = 0;
        }
        
        return $stats;
    }

    public function logEvent($eventType, $eventData = []) {
        $query = "INSERT INTO analytics (event_type, event_data, ip_address, user_agent, page_url) 
                  VALUES (:event_type, :event_data, :ip_address, :user_agent, :page_url)";
        
        $stmt = $this->conn->prepare($query);
        return $stmt->execute([
            'event_type' => $eventType,
            'event_data' => json_encode($eventData),
            'ip_address' => $_SERVER['REMOTE_ADDR'] ?? null,
            'user_agent' => $_SERVER['HTTP_USER_AGENT'] ?? null,
            'page_url' => $_SERVER['HTTP_REFERER'] ?? null
        ]);
    }
}

// Rate limiting class
class RateLimiter {
    private $cacheDir;
    
    public function __construct() {
        $this->cacheDir = sys_get_temp_dir() . '/madmedia_rate_limit/';
        if (!is_dir($this->cacheDir)) {
            mkdir($this->cacheDir, 0777, true);
        }
    }
    
    public function checkLimit($identifier, $maxRequests = 100, $timeWindow = 3600) {
        $cacheFile = $this->cacheDir . md5($identifier);
        $currentTime = time();
        
        if (file_exists($cacheFile)) {
            $data = json_decode(file_get_contents($cacheFile), true);
            
            // Clean old entries
            $data['requests'] = array_filter($data['requests'], function($timestamp) use ($currentTime, $timeWindow) {
                return ($currentTime - $timestamp) < $timeWindow;
            });
            
            if (count($data['requests']) >= $maxRequests) {
                return false;
            }
            
            $data['requests'][] = $currentTime;
        } else {
            $data = ['requests' => [$currentTime]];
        }
        
        file_put_contents($cacheFile, json_encode($data));
        return true;
    }
}

// Main router
try {
    $database = new DatabaseManager();
    $db = $database->connect();
    
    $method = $_SERVER['REQUEST_METHOD'];
    $path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
    $path = rtrim($path, '/');
    
    // Remove base path
    $basePath = '/api';
    if (strpos($path, $basePath) === 0) {
        $path = substr($path, strlen($basePath));
    }
    
    // Rate limiting
    $rateLimiter = new RateLimiter();
    $clientId = $_SERVER['REMOTE_ADDR'] . '_' . ($_SERVER['HTTP_USER_AGENT'] ?? '');
    
    if (!$rateLimiter->checkLimit($clientId, 200, 3600)) {
        http_response_code(429);
        echo json_encode([
            'error' => 'Rate limit exceeded',
            'message' => 'Too many requests. Please try again later.',
            'retry_after' => 3600
        ]);
        exit();
    }
    
    // Route handling
    switch($path) {
        case '/services':
            $serviceManager = new ServiceManager($db);
            
            if ($method === 'GET') {
                $services = $serviceManager->getAllServices();
                echo json_encode([
                    'status' => 'success',
                    'data' => $services,
                    'total' => count($services)
                ]);
            }
            break;

        case '/projects':
            $projectManager = new ProjectManager($db);
            
            if ($method === 'GET') {
                $filters = $_GET;
                $projects = $projectManager->getAllProjects($filters);
                
                echo json_encode([
                    'status' => 'success',
                    'data' => $projects,
                    'total' => count($projects),
                    'filters_applied' => array_keys(array_filter($filters))
                ]);
                
            } elseif ($method === 'POST') {
                $input = json_decode(file_get_contents('php://input'), true);
                $result = $projectManager->createProject($input);
                
                if ($result['success']) {
                    http_response_code(201);
                } else {
                    http_response_code(400);
                }
                
                echo json_encode($result);
            }
            break;

        case (preg_match('/\/projects\/(\d+)/', $path, $matches) ? true : false):
            $projectManager = new ProjectManager($db);
            $projectId = $matches[1];
            
            if ($method === 'GET') {
                $project = $projectManager->getProjectById($projectId);
                
                if ($project) {
                    echo json_encode([
                        'status' => 'success',
                        'data' => $project
                    ]);
                } else {
                    http_response_code(404);
                    echo json_encode(['error' => 'Project not found']);
                }
                
            } elseif ($method === 'PUT') {
                $input = json_decode(file_get_contents('php://input'), true);
                $result = $projectManager->updateProject($projectId, $input);
                
                echo json_encode($result);
            }
            break;

        case '/contact':
            $contactManager = new ContactManager($db);
            
            if ($method === 'POST') {
                $input = json_decode(file_get_contents('php://input'), true);
                $result = $contactManager->saveMessage($input);
                
                if ($result['success']) {
                    http_response_code(201);
                } else {
                    http_response_code(400);
                }
                
                echo json_encode($result);
                
            } elseif ($method === 'GET') {
                $filters = $_GET;
                $messages = $contactManager->getMessages($filters);
                
                echo json_encode([
                    'status' => 'success',
                    'data' => $messages,
                    'total' => count($messages)
                ]);
            }
            break;

        case '/analytics':
            $analyticsManager = new AnalyticsManager($db);
            
            if ($method === 'GET') {
                $stats = $analyticsManager->getOverallStats();
                echo json_encode([
                    'status' => 'success',
                    'data' => $stats,
                    'last_updated' => date('c')
                ]);
                
            } elseif ($method === 'POST') {
                $input = json_decode(file_get_contents('php://input'), true);
                $result = $analyticsManager->logEvent(
                    $input['event_type'] ?? 'unknown',
                    $input['event_data'] ?? []
                );
                
                echo json_encode(['success' => $result]);
            }
            break;

        case '/portfolio':
            $projectManager = new ProjectManager($db);
            $filters = array_merge($_GET, ['status' => 'completed']);
            $projects = $projectManager->getAllProjects($filters);
            
            echo json_encode([
                'status' => 'success',
                'data' => $projects,
                'total' => count($projects)
            ]);
            break;

        case '/stats':
            $projectManager = new ProjectManager($db);
            $contactManager = new ContactManager($db);
            $analyticsManager = new AnalyticsManager($db);
            
            $stats = [
                'projects' => $projectManager->getProjectStats(),
                'contacts' => $contactManager->getContactStats(),
                'overall' => $analyticsManager->getOverallStats()
            ];
            
            echo json_encode([
                'status' => 'success',
                'data' => $stats,
                'generated_at' => date('c')
            ]);
            break;

        case '/health':
            $health = [
                'status' => 'healthy',
                'timestamp' => date('c'),
                'service' => 'MADMEDIA PHP API',
                'version' => '2.0.0',
                'php_version' => PHP_VERSION,
                'components' => [
                    'database' => 'healthy',
                    'file_system' => is_writable('./') ? 'healthy' : 'warning',
                    'memory_usage' => round(memory_get_usage(true) / 1024 / 1024, 2) . ' MB'
                ]
            ];
            
            // Test database connection
            try {
                $stmt = $db->query("SELECT 1");
                $health['components']['database'] = 'healthy';
            } catch (Exception $e) {
                $health['components']['database'] = 'error: ' . $e->getMessage();
                $health['status'] = 'degraded';
            }
            
            echo json_encode($health);
            break;

        case '/search':
            if ($method === 'GET') {
                $query = $_GET['q'] ?? '';
                $category = $_GET['category'] ?? 'all';
                
                if (empty($query)) {
                    echo json_encode(['error' => 'Search query is required']);
                    break;
                }
                
                $results = [];
                
                // Search in projects
                if ($category === 'all' || $category === 'projects') {
                    $stmt = $db->prepare("SELECT 'project' as type, id, title, description FROM projects WHERE title LIKE :query OR description LIKE :query LIMIT 10");
                    $stmt->execute(['query' => "%{$query}%"]);
                    $results = array_merge($results, $stmt->fetchAll());
                }
                
                // Search in services
                if ($category === 'all' || $category === 'services') {
                    $stmt = $db->prepare("SELECT 'service' as type, id, name as title, description FROM services WHERE name LIKE :query OR description LIKE :query LIMIT 10");
                    $stmt->execute(['query' => "%{$query}%"]);
                    $results = array_merge($results, $stmt->fetchAll());
                }
                
                echo json_encode([
                    'status' => 'success',
                    'data' => $results,
                    'query' => $query,
                    'total' => count($results)
                ]);
            }
            break;

        default:
            http_response_code(404);
            echo json_encode([
                'error' => 'Endpoint not found',
                'status' => 404,
                'available_endpoints' => [
                    'GET /api/health - Health check',
                    'GET /api/services - List services',
                    'GET /api/projects - List projects',
                    'POST /api/projects - Create project',
                    'GET /api/projects/{id} - Get project details',
                    'PUT /api/projects/{id} - Update project',
                    'POST /api/contact - Submit contact form',
                    'GET /api/contact - Get contact messages',
                    'GET /api/analytics - Get analytics data',
                    'POST /api/analytics - Log analytics event',
                    'GET /api/portfolio - Get portfolio projects',
                    'GET /api/stats - Get comprehensive statistics',
                    'GET /api/search?q={query} - Search content'
                ]
            ]);
            break;
    }
    
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode([
        'error' => 'Internal server error',
        'message' => $e->getMessage(),
        'status' => 500
    ]);
    
    // Log the error
    error_log("MADMEDIA API Error: " . $e->getMessage() . " at " . $e->getFile() . ":" . $e->getLine());
}

// Utility functions
function validateInput($data, $rules) {
    $errors = [];
    
    foreach ($rules as $field => $rule) {
        if ($rule['required'] && empty($data[$field])) {
            $errors[] = "{$field} is required";
            continue;
        }
        
        if (!empty($data[$field])) {
            if (isset($rule['type'])) {
                switch ($rule['type']) {
                    case 'email':
                        if (!filter_var($data[$field], FILTER_VALIDATE_EMAIL)) {
                            $errors[] = "{$field} must be a valid email";
                        }
                        break;
                    case 'url':
                        if (!filter_var($data[$field], FILTER_VALIDATE_URL)) {
                            $errors[] = "{$field} must be a valid URL";
                        }
                        break;
                    case 'numeric':
                        if (!is_numeric($data[$field])) {
                            $errors[] = "{$field} must be numeric";
                        }
                        break;
                }
            }
            
            if (isset($rule['min_length']) && strlen($data[$field]) < $rule['min_length']) {
                $errors[] = "{$field} must be at least {$rule['min_length']} characters";
            }
            
            if (isset($rule['max_length']) && strlen($data[$field]) > $rule['max_length']) {
                $errors[] = "{$field} must not exceed {$rule['max_length']} characters";
            }
        }
    }
    
    return $errors;
}

function generateSecureToken($length = 32) {
    return bin2hex(random_bytes($length));
}

function formatCurrency($amount, $currency = 'USD') {
    return number_format($amount, 2) . ' ' . $currency;
}

function timeAgo($datetime) {
    $time = time() - strtotime($datetime);
    
    if ($time < 60) return 'just now';
    if ($time < 3600) return floor($time/60) . ' minutes ago';
    if ($time < 86400) return floor($time/3600) . ' hours ago';
    if ($time < 2592000) return floor($time/86400) . ' days ago';
    
    return date('M j, Y', strtotime($datetime));
}

// CORS headers for development
if ($_SERVER['SERVER_NAME'] === 'localhost' || strpos($_SERVER['SERVER_NAME'], '127.0.0.1') !== false) {
    header('Access-Control-Allow-Origin: *');
    header('Access-Control-Allow-Credentials: true');
}

// Security headers
header('X-Content-Type-Options: nosniff');
header('X-Frame-Options: DENY');
header('X-XSS-Protection: 1; mode=block');
header('Strict-Transport-Security: max-age=31536000; includeSubDomains');

?>
