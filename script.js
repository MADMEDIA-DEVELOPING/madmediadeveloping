/**
 * MADMEDIA DEVELOPING - Interactive JavaScript
 * Advanced animations and user interactions
 */

// Global variables
let isLoading = true;
let animationFrameId;
let mouseX = 0;
let mouseY = 0;

// DOM Elements
const elements = {
    loadingScreen: null,
    navbar: null,
    navToggle: null,
    navMenu: null,
    heroStats: null,
    serviceCards: null,
    portfolioGrid: null,
    contactForm: null,
    terminalModal: null
};

// Initialize when DOM is loaded
document.addEventListener('DOMContentLoaded', function() {
    initializeElements();
    initializeLoading();
    initializeNavigation();
    initializeAnimations();
    initializePortfolio();
    initializeContact();
    initializeParticles();
    initializeScrollEffects();
    initializeMouseTracking();
});

// Initialize DOM elements
function initializeElements() {
    elements.loadingScreen = document.getElementById('loadingScreen');
    elements.navbar = document.getElementById('navbar');
    elements.navToggle = document.getElementById('navToggle');
    elements.navMenu = document.getElementById('navMenu');
    elements.heroStats = document.querySelectorAll('.stat-number');
    elements.serviceCards = document.querySelectorAll('.service-card');
    elements.portfolioGrid = document.getElementById('portfolioGrid');
    elements.contactForm = document.getElementById('contactForm');
    elements.terminalModal = document.getElementById('terminalModal');
}

// Loading Screen Animation
function initializeLoading() {
    setTimeout(() => {
        elements.loadingScreen.style.opacity = '0';
        setTimeout(() => {
            elements.loadingScreen.style.display = 'none';
            isLoading = false;
            startHeroAnimations();
        }, 500);
    }, 3000);
}

// Navigation functionality
function initializeNavigation() {
    // Mobile menu toggle
    elements.navToggle.addEventListener('click', () => {
        elements.navMenu.classList.toggle('active');
        elements.navToggle.classList.toggle('active');
    });

    // Smooth scrolling for navigation links
    document.querySelectorAll('.nav-link').forEach(link => {
        link.addEventListener('click', (e) => {
            e.preventDefault();
            const targetId = link.getAttribute('href').substring(1);
            scrollToSection(targetId);
            
            // Close mobile menu
            elements.navMenu.classList.remove('active');
            elements.navToggle.classList.remove('active');
        });
    });

    // Navbar scroll effect
    window.addEventListener('scroll', () => {
        if (window.scrollY > 100) {
            elements.navbar.classList.add('scrolled');
        } else {
            elements.navbar.classList.remove('scrolled');
        }
    });
}

// Scroll to section function
function scrollToSection(sectionId) {
    const section = document.getElementById(sectionId);
    if (section) {
        const offsetTop = section.offsetTop - 80;
        window.scrollTo({
            top: offsetTop,
            behavior: 'smooth'
        });
    }
}

// Hero animations
function startHeroAnimations() {
    // Animate counter numbers
    elements.heroStats.forEach((stat, index) => {
        const target = parseInt(stat.getAttribute('data-target'));
        animateCounter(stat, target, 2000 + (index * 500));
    });

    // Glitch effect activation
    setInterval(() => {
        if (Math.random() < 0.1) {
            document.querySelector('.glitch').style.animation = 'none';
            setTimeout(() => {
                document.querySelector('.glitch').style.animation = 'glitch 3s infinite';
            }, 100);
        }
    }, 5000);
}

// Counter animation
function animateCounter(element, target, duration) {
    let start = 0;
    const increment = target / (duration / 16);
    
    function updateCounter() {
        start += increment;
        if (start < target) {
            element.textContent = Math.floor(start);
            requestAnimationFrame(updateCounter);
        } else {
            element.textContent = target;
        }
    }
    
    updateCounter();
}

// Initialize scroll-triggered animations
function initializeAnimations() {
    const observerOptions = {
        threshold: 0.1,
        rootMargin: '0px 0px -50px 0px'
    };

    const observer = new IntersectionObserver((entries) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.classList.add('fade-in');
            }
        });
    }, observerOptions);

    // Observe service cards
    elements.serviceCards.forEach(card => {
        observer.observe(card);
    });

    // Observe team members
    document.querySelectorAll('.team-member').forEach(member => {
        observer.observe(member);
    });
}

// Portfolio functionality
function initializePortfolio() {
    loadPortfolioProjects();
    initializePortfolioFilter();
}

// Load portfolio projects from API
async function loadPortfolioProjects() {
    try {
        const response = await fetch('/api/projects');
        const data = await response.json();
        renderPortfolioProjects(data.projects || portfolioData);
    } catch (error) {
        console.log('Using static portfolio data');
        renderPortfolioProjects(portfolioData);
    }
}

// Static portfolio data fallback
const portfolioData = [
    {
        id: 1,
        title: "E-Commerce",
        description: "Next-generation e-commerce platform",
        category: "web",
        technologies: ["React", "Node.js", "TensorFlow", "PostgreSQL"],
        image: "fas fa-shopping-cart"
    },
    {
        id: 2,
        title: "Mobile",
        description: "Mobile app for healthcare diagnostics",
        category: "mobile",
        technologies: ["React Native", "Python", "PyTorch", "MongoDB, Java"],
        image: "fas fa-heartbeat"
    },
    {
        id: 3,
        title: "CloudMatrix",
        description: "Enterprise cloud management platform with real-time analytics",
        category: "ai",
        technologies: ["Vue.js", "Python", "Kubernetes", "Redis"],
        image: "fas fa-network-wired"
    },
    {
        id: 4,
        title: "CryptoVault",
        description: "Secure cryptocurrency trading platform with advanced analytics",
        category: "web",
        technologies: ["Next.js", "Solidity", "Web3.js", "GraphQL"],
        image: "fas fa-coins"
    },
    {
        id: 5,
        title: "ARConnect",
        description: "Augmented reality social networking mobile application",
        category: "mobile",
        technologies: ["Unity", "ARKit", "Firebase", "Swift"],
        image: "fas fa-vr-cardboard"
    },
    {
        id: 6,
        title: "DataMind",
        description: "Machine learning platform for predictive business analytics",
        category: "ai",
        technologies: ["Python", "Scikit-learn", "D3.js", "PostgreSQL"],
        image: "fas fa-chart-line"
    }
];

// Render portfolio projects
function renderPortfolioProjects(projects, filterCategory = 'all') {
    const filteredProjects = filterCategory === 'all' 
        ? projects 
        : projects.filter(project => project.category === filterCategory);

    elements.portfolioGrid.innerHTML = filteredProjects.map(project => `
        <div class="portfolio-item" data-category="${project.category}">
            <div class="portfolio-image">
                <i class="${project.image}"></i>
            </div>
            <div class="portfolio-content">
                <h3 class="portfolio-title">${project.title}</h3>
                <p class="portfolio-description">${project.description}</p>
                <div class="portfolio-tags">
                    ${project.technologies.map(tech => `<span class="portfolio-tag">${tech}</span>`).join('')}
                </div>
            </div>
        </div>
    `).join('');

    // Animate portfolio items
    gsap.fromTo('.portfolio-item', 
        { opacity: 0, y: 50 },
        { opacity: 1, y: 0, duration: 0.6, stagger: 0.1 }
    );
}

// Portfolio filter functionality
function initializePortfolioFilter() {
    document.querySelectorAll('.filter-btn').forEach(btn => {
        btn.addEventListener('click', () => {
            // Update active filter
            document.querySelectorAll('.filter-btn').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');
            
            // Filter projects
            const filterCategory = btn.getAttribute('data-filter');
            renderPortfolioProjects(portfolioData, filterCategory);
        });
    });
}

// Contact form functionality
function initializeContact() {
    elements.contactForm.addEventListener('submit', async (e) => {
        e.preventDefault();
        
        const submitBtn = elements.contactForm.querySelector('button[type="submit"]');
        const originalText = submitBtn.innerHTML;
        
        // Show loading state
        submitBtn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Sending...';
        submitBtn.disabled = true;
        
        try {
            const formData = new FormData(elements.contactForm);
            const data = Object.fromEntries(formData.entries());
            
            const response = await fetch('/api/contact', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                },
                body: JSON.stringify(data)
            });
            
            if (response.ok) {
                showNotification('Message sent successfully!', 'success');
                elements.contactForm.reset();
                showTerminal();
            } else {
                throw new Error('Failed to send message');
            }
        } catch (error) {
            showNotification('Failed to send message. Please try again.', 'error');
        } finally {
            submitBtn.innerHTML = originalText;
            submitBtn.disabled = false;
        }
    });
}

// Notification system
function showNotification(message, type = 'info') {
    const notification = document.createElement('div');
    notification.className = `notification notification-${type}`;
    notification.innerHTML = `
        <i class="fas fa-${type === 'success' ? 'check' : type === 'error' ? 'exclamation' : 'info'}"></i>
        <span>${message}</span>
    `;
    
    document.body.appendChild(notification);
    
    setTimeout(() => {
        notification.style.transform = 'translateX(0)';
        notification.style.opacity = '1';
    }, 100);
    
    setTimeout(() => {
        notification.style.transform = 'translateX(100%)';
        notification.style.opacity = '0';
        setTimeout(() => notification.remove(), 300);
    }, 4000);
}

// Terminal modal
function showTerminal() {
    elements.terminalModal.style.display = 'flex';
    setTimeout(() => {
        elements.terminalModal.style.opacity = '1';
    }, 10);
    
    // Simulate terminal output
    const terminalBody = document.getElementById('terminalBody');
    setTimeout(() => {
        terminalBody.innerHTML += `
            <div class="terminal-line">
                <span class="prompt">madmedia@server:~$</span>
                <span class="command">process_contact_form --priority=high</span>
            </div>
            <div class="terminal-output">
                <p>✓ Contact form processed successfully</p>
                <p>✓ Notification sent to team</p>
                <p>✓ Auto-response email queued</p>
                <p>→ We'll get back to you within 24 hours!</p>
            </div>
        `;
    }, 1000);
}

function closeTerminal() {
    elements.terminalModal.style.opacity = '0';
    setTimeout(() => {
        elements.terminalModal.style.display = 'none';
    }, 300);
}

// Particle system
function initializeParticles() {
    const particleContainer = document.querySelector('.floating-particles');
    
    for (let i = 0; i < 50; i++) {
        createParticle(particleContainer);
    }
}

function createParticle(container) {
    const particle = document.createElement('div');
    particle.className = 'particle';
    particle.style.cssText = `
        position: absolute;
        width: ${Math.random() * 4 + 1}px;
        height: ${Math.random() * 4 + 1}px;
        background: ${Math.random() > 0.5 ? 'var(--primary-color)' : 'var(--secondary-color)'};
        border-radius: 50%;
        pointer-events: none;
        opacity: ${Math.random() * 0.5 + 0.2};
        left: ${Math.random() * 100}%;
        top: ${Math.random() * 100}%;
        animation: particleFloat ${Math.random() * 10 + 10}s linear infinite;
        animation-delay: ${Math.random() * 5}s;
    `;
    
    container.appendChild(particle);
    
    // Remove particle after animation
    setTimeout(() => {
        if (particle.parentNode) {
            particle.remove();
            createParticle(container);
        }
    }, 15000);
}

// Mouse tracking for interactive effects
function initializeMouseTracking() {
    document.addEventListener('mousemove', (e) => {
        mouseX = e.clientX;
        mouseY = e.clientY;
        
        // Update cursor trail
        createCursorTrail(mouseX, mouseY);
        
        // Parallax effect on service cards
        updateParallaxEffect();
    });
}

// Cursor trail effect
function createCursorTrail(x, y) {
    const trail = document.createElement('div');
    trail.className = 'cursor-trail';
    trail.style.cssText = `
        position: fixed;
        left: ${x}px;
        top: ${y}px;
        width: 6px;
        height: 6px;
        background: radial-gradient(circle, var(--primary-color), transparent);
        border-radius: 50%;
        pointer-events: none;
        z-index: 9999;
        animation: trailFade 0.8s ease-out forwards;
    `;
    
    document.body.appendChild(trail);
    
    setTimeout(() => trail.remove(), 800);
}

// Parallax effect for service cards
function updateParallaxEffect() {
    elements.serviceCards.forEach((card, index) => {
        const rect = card.getBoundingClientRect();
        const centerX = rect.left + rect.width / 2;
        const centerY = rect.top + rect.height / 2;
        
        const deltaX = (mouseX - centerX) / 50;
        const deltaY = (mouseY - centerY) / 50;
        
        card.style.transform = `translate(${deltaX}px, ${deltaY}px) rotateX(${deltaY * 0.1}deg) rotateY(${deltaX * 0.1}deg)`;
    });
}

// Scroll effects and section reveals
function initializeScrollEffects() {
    const sections = document.querySelectorAll('section');
    
    const scrollObserver = new IntersectionObserver((entries) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.classList.add('section-visible');
                
                // Trigger specific animations based on section
                const sectionId = entry.target.id;
                switch(sectionId) {
                    case 'services':
                        animateServiceCards();
                        break;
                    case 'team':
                        animateTeamMembers();
                        break;
                    case 'contact':
                        animateContactSection();
                        break;
                }
            }
        });
    }, {
        threshold: 0.2
    });
    
    sections.forEach(section => {
        scrollObserver.observe(section);
    });
}

// Service cards animation
function animateServiceCards() {
    elements.serviceCards.forEach((card, index) => {
        setTimeout(() => {
            card.style.animation = `slideInUp 0.8s ease ${index * 0.2}s forwards`;
            card.style.opacity = '1';
        }, index * 200);
    });
}

// Team members animation
function animateTeamMembers() {
    const teamMembers = document.querySelectorAll('.team-member');
    teamMembers.forEach((member, index) => {
        setTimeout(() => {
            member.style.animation = `zoomIn 0.8s ease forwards`;
            member.style.opacity = '1';
        }, index * 300);
    });
}

// Contact section animation
function animateContactSection() {
    const contactInfo = document.querySelector('.contact-info');
    const contactForm = document.querySelector('.contact-form');
    
    setTimeout(() => {
        contactInfo.style.animation = 'slideInLeft 0.8s ease forwards';
        contactForm.style.animation = 'slideInRight 0.8s ease forwards';
    }, 200);
}

// Advanced typing effect for hero text
function typeWriter(element, text, speed = 100) {
    let i = 0;
    element.innerHTML = '';
    
    function type() {
        if (i < text.length) {
            element.innerHTML += text.charAt(i);
            i++;
            setTimeout(type, speed);
        }
    }
    
    type();
}

// Matrix digital rain effect
function initializeMatrixRain() {
    const canvas = document.createElement('canvas');
    const ctx = canvas.getContext('2d');
    
    canvas.style.position = 'absolute';
    canvas.style.top = '0';
    canvas.style.left = '0';
    canvas.style.width = '100%';
    canvas.style.height = '100%';
    canvas.style.opacity = '0.1';
    canvas.style.pointerEvents = 'none';
    
    document.querySelector('.hero-background').appendChild(canvas);
    
    function resizeCanvas() {
        canvas.width = window.innerWidth;
        canvas.height = window.innerHeight;
    }
    
    resizeCanvas();
    window.addEventListener('resize', resizeCanvas);
    
    const chars = '01';
    const fontSize = 14;
    const columns = canvas.width / fontSize;
    const drops = [];
    
    for (let i = 0; i < columns; i++) {
        drops[i] = 1;
    }
    
    function drawMatrix() {
        ctx.fillStyle = 'rgba(10, 10, 10, 0.05)';
        ctx.fillRect(0, 0, canvas.width, canvas.height);
        
        ctx.fillStyle = '#00d4ff';
        ctx.font = fontSize + 'px monospace';
        
        for (let i = 0; i < drops.length; i++) {
            const text = chars[Math.floor(Math.random() * chars.length)];
            ctx.fillText(text, i * fontSize, drops[i] * fontSize);
            
            if (drops[i] * fontSize > canvas.height && Math.random() > 0.975) {
                drops[i] = 0;
            }
            drops[i]++;
        }
    }
    
    setInterval(drawMatrix, 50);
}

// Service card hover effects
elements.serviceCards.forEach(card => {
    card.addEventListener('mouseenter', () => {
        card.style.transform = 'translateY(-15px) rotateX(10deg)';
        card.style.boxShadow = '0 30px 80px rgba(0, 212, 255, 0.3)';
    });
    
    card.addEventListener('mouseleave', () => {
        card.style.transform = 'translateY(0) rotateX(0deg)';
        card.style.boxShadow = 'none';
    });
});

// Smooth page transitions
function initializePageTransitions() {
    const links = document.querySelectorAll('a[href^="#"]');
    
    links.forEach(link => {
        link.addEventListener('click', (e) => {
            e.preventDefault();
            
            const targetId = link.getAttribute('href').substring(1);
            const targetSection = document.getElementById(targetId);
            
            if (targetSection) {
                // Add transition effect
                document.body.style.transition = 'opacity 0.3s ease';
                document.body.style.opacity = '0.7';
                
                setTimeout(() => {
                    targetSection.scrollIntoView({
                        behavior: 'smooth',
                        block: 'start'
                    });
                    
                    document.body.style.opacity = '1';
                }, 150);
            }
        });
    });
}

// Performance monitoring
function initializePerformanceMonitoring() {
    // Monitor frame rate
    let fps = 0;
    let lastTime = performance.now();
    
    function measureFPS() {
        const now = performance.now();
        fps = 1000 / (now - lastTime);
        lastTime = now;
        
        if (fps < 30) {
            console.warn('Low FPS detected:', fps);
            // Reduce animation complexity
            reduceAnimations();
        }
        
        requestAnimationFrame(measureFPS);
    }
    
    measureFPS();
}

// Reduce animations for better performance
function reduceAnimations() {
    document.body.classList.add('reduced-animations');
}

// Easter egg - Konami code
function initializeEasterEgg() {
    let konamiCode = [];
    const sequence = [38, 38, 40, 40, 37, 39, 37, 39, 66, 65]; // ↑↑↓↓←→←→BA
    
    document.addEventListener('keydown', (e) => {
        konamiCode.push(e.keyCode);
        
        if (konamiCode.length > sequence.length) {
            konamiCode.shift();
        }
        
        if (konamiCode.toString() === sequence.toString()) {
            activateEasterEgg();
        }
    });
}

function activateEasterEgg() {
    // Activate special effects
    document.body.classList.add('easter-egg-mode');
    
    showNotification('🚀 DEVELOPER MODE ACTIVATED! 🚀', 'success');
    
    // Add special animations
    setTimeout(() => {
        document.body.classList.remove('easter-egg-mode');
    }, 10000);
}

// Initialize advanced features
function initializeAdvancedFeatures() {
    initializeMatrixRain();
    initializePageTransitions();
    initializePerformanceMonitoring();
    initializeEasterEgg();
}

// Service worker registration for PWA functionality
if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
        navigator.serviceWorker.register('/sw.js')
            .then(registration => {
                console.log('SW registered: ', registration);
            })
            .catch(registrationError => {
                console.log('SW registration failed: ', registrationError);
            });
    });
}

// API utility functions
class APIClient {
    constructor(baseURL = '/api') {
        this.baseURL = baseURL;
    }
    
    async request(endpoint, options = {}) {
        try {
            const response = await fetch(`${this.baseURL}${endpoint}`, {
                headers: {
                    'Content-Type': 'application/json',
                    ...options.headers
                },
                ...options
            });
            
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            return await response.json();
        } catch (error) {
            console.error('API request failed:', error);
            throw error;
        }
    }
    
    async get(endpoint) {
        return this.request(endpoint);
    }
    
    async post(endpoint, data) {
        return this.request(endpoint, {
            method: 'POST',
            body: JSON.stringify(data)
        });
    }
}

// Global API client instance
window.api = new APIClient();

// Initialize everything when page loads
window.addEventListener('load', () => {
    initializeAdvancedFeatures();
});

// Add CSS animations dynamically
const style = document.createElement('style');
style.textContent = `
    @keyframes slideInUp {
        from {
            opacity: 0;
            transform: translateY(50px);
        }
        to {
            opacity: 1;
            transform: translateY(0);
        }
    }
    
    @keyframes particleFloat {
        from {
            transform: translateY(100vh) rotate(0deg);
            opacity: 0;
        }
        10% {
            opacity: 1;
        }
        90% {
            opacity: 1;
        }
        to {
            transform: translateY(-100px) rotate(360deg);
            opacity: 0;
        }
    }
    
    @keyframes trailFade {
        from {
            opacity: 1;
            transform: scale(1);
        }
        to {
            opacity: 0;
            transform: scale(0);
        }
    }
    
    .notification {
        position: fixed;
        top: 2rem;
        right: 2rem;
        background: var(--glass-bg);
        border: 1px solid var(--glass-border);
        border-radius: 10px;
        padding: 1rem 1.5rem;
        color: var(--text-primary);
        display: flex;
        align-items: center;
        gap: 0.5rem;
        transform: translateX(100%);
        opacity: 0;
        transition: all 0.3s ease;
        z-index: 10001;
        backdrop-filter: blur(20px);
    }
    
    .notification-success {
        border-left: 4px solid var(--success-color);
    }
    
    .notification-error {
        border-left: 4px solid var(--error-color);
    }
    
    .easter-egg-mode {
        animation: rainbowBg 2s ease infinite;
    }
    
    @keyframes rainbowBg {
        0% { filter: hue-rotate(0deg); }
        100% { filter: hue-rotate(360deg); }
    }
    
    .reduced-animations * {
        animation-duration: 0.1s !important;
        transition-duration: 0.1s !important;
    }
`;

document.head.appendChild(style);

// Utility functions
const utils = {
    // Debounce function for performance
    debounce(func, wait) {
        let timeout;
        return function executedFunction(...args) {
            const later = () => {
                clearTimeout(timeout);
                func(...args);
            };
            clearTimeout(timeout);
            timeout = setTimeout(later, wait);
        };
    },
    
    // Throttle function for scroll events
    throttle(func, limit) {
        let inThrottle;
        return function() {
            const args = arguments;
            const context = this;
            if (!inThrottle) {
                func.apply(context, args);
                inThrottle = true;
                setTimeout(() => inThrottle = false, limit);
            }
        };
    },
    
    // Random number generator
    random(min, max) {
        return Math.random() * (max - min) + min;
    },
    
    // Linear interpolation
    lerp(start, end, factor) {
        return start + (end - start) * factor;
    }
};

// Global utilities
window.utils = utils;
window.scrollToSection = scrollToSection;
window.closeTerminal = closeTerminal;
window.showTerminal = showTerminal;

console.log('%c🚀 MADMEDIA DEVELOPING', 'color: #00d4ff; font-size: 2rem; font-weight: bold;');
console.log('%cWelcome to the future of web development!', 'color: #ff00ff; font-size: 1rem;');
