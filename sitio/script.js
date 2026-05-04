// ============================================================
// script.js — Network nodes splash + portfolio animations
// ============================================================

// ── NETWORK CANVAS ──────────────────────────────────────────
const canvas = document.getElementById('network-canvas');
const ctx    = canvas.getContext('2d');

let nodes = [];
let animFrame;

const NODE_COUNT  = 80;
const MAX_DIST    = 140;
const NODE_COLOR  = 'rgba(200,245,66,';
const LINE_COLOR  = 'rgba(200,245,66,';

function resize() {
  canvas.width  = window.innerWidth;
  canvas.height = window.innerHeight;
}

function createNodes() {
  nodes = [];
  for (let i = 0; i < NODE_COUNT; i++) {
    nodes.push({
      x:  Math.random() * canvas.width,
      y:  Math.random() * canvas.height,
      vx: (Math.random() - 0.5) * 0.5,
      vy: (Math.random() - 0.5) * 0.5,
      r:  Math.random() * 1.5 + 0.5,
    });
  }
}

function drawNetwork() {
  ctx.clearRect(0, 0, canvas.width, canvas.height);

  // Update positions
  nodes.forEach(n => {
    n.x += n.vx;
    n.y += n.vy;
    if (n.x < 0 || n.x > canvas.width)  n.vx *= -1;
    if (n.y < 0 || n.y > canvas.height) n.vy *= -1;
  });

  // Draw connections
  for (let i = 0; i < nodes.length; i++) {
    for (let j = i + 1; j < nodes.length; j++) {
      const dx   = nodes[i].x - nodes[j].x;
      const dy   = nodes[i].y - nodes[j].y;
      const dist = Math.sqrt(dx * dx + dy * dy);

      if (dist < MAX_DIST) {
        const alpha = (1 - dist / MAX_DIST) * 0.4;
        ctx.beginPath();
        ctx.moveTo(nodes[i].x, nodes[i].y);
        ctx.lineTo(nodes[j].x, nodes[j].y);
        ctx.strokeStyle = LINE_COLOR + alpha + ')';
        ctx.lineWidth   = 0.6;
        ctx.stroke();
      }
    }
  }

  // Draw nodes
  nodes.forEach(n => {
    ctx.beginPath();
    ctx.arc(n.x, n.y, n.r, 0, Math.PI * 2);
    ctx.fillStyle = NODE_COLOR + '0.7)';
    ctx.fill();
  });

  animFrame = requestAnimationFrame(drawNetwork);
}

// Init canvas
resize();
createNodes();
drawNetwork();
window.addEventListener('resize', () => { resize(); createNodes(); });

// ── SPLASH ENTER BUTTON ─────────────────────────────────────
const splash    = document.getElementById('splash');
const portfolio = document.getElementById('portfolio');
const enterBtn  = document.getElementById('enterBtn');

enterBtn.addEventListener('click', () => {
  splash.classList.add('hidden');
  portfolio.classList.add('visible');

  // Stop canvas animation after transition to save resources
  setTimeout(() => {
    cancelAnimationFrame(animFrame);
  }, 900);
});

// ── TIMELINE SCROLL ANIMATION ───────────────────────────────
const timelineItems = document.querySelectorAll('.timeline-item');

const timelineObserver = new IntersectionObserver((entries) => {
  entries.forEach((entry, i) => {
    if (entry.isIntersecting) {
      setTimeout(() => {
        entry.target.classList.add('visible');
      }, i * 120);
    }
  });
}, { threshold: 0.15 });

timelineItems.forEach(item => timelineObserver.observe(item));

// ── NAV ACTIVE SECTION ──────────────────────────────────────
const sections = document.querySelectorAll('section[id]');
const navLinks = document.querySelectorAll('.nav-links a');

const sectionObserver = new IntersectionObserver((entries) => {
  entries.forEach(entry => {
    if (entry.isIntersecting) {
      navLinks.forEach(link => {
        link.style.color = '';
        if (link.getAttribute('href') === `#${entry.target.id}`) {
          link.style.color = '#c8f542';
        }
      });
    }
  });
}, { threshold: 0.4 });

sections.forEach(s => sectionObserver.observe(s));
