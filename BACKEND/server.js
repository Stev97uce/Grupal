const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;
const ENVIRONMENT = process.env.ENVIRONMENT || 'development';

// MySQL Connection Pool
const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'appuser',
  password: process.env.DB_PASSWORD || 'apppassword',
  database: process.env.DB_NAME || 'visitor_counter',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  enableKeepAlive: true,
  keepAliveInitialDelay: 0
});

// Middleware
app.use(cors());
app.use(express.json());

// Database health check
async function checkDatabase() {
  try {
    const connection = await pool.getConnection();
    await connection.ping();
    connection.release();
    return true;
  } catch (error) {
    console.error('Database connection error:', error);
    return false;
  }
}

// Routes
app.get('/health', async (req, res) => {
  const dbHealthy = await checkDatabase();
  const status = dbHealthy ? 'healthy' : 'unhealthy';
  const statusCode = dbHealthy ? 200 : 503;
  
  res.status(statusCode).json({ 
    status,
    environment: ENVIRONMENT,
    database: dbHealthy ? 'connected' : 'disconnected',
    timestamp: new Date().toISOString() 
  });
});

app.get('/api/visitors', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT count FROM visitors WHERE id = 1');
    const count = rows.length > 0 ? rows[0].count : 0;
    
    res.json({ 
      count,
      environment: ENVIRONMENT,
      message: 'Current visitor count'
    });
  } catch (error) {
    console.error('Error fetching visitor count:', error);
    res.status(500).json({ 
      error: 'Database error',
      message: error.message 
    });
  }
});

app.post('/api/visitors/increment', async (req, res) => {
  const connection = await pool.getConnection();
  
  try {
    await connection.beginTransaction();
    
    // Get current count
    const [rows] = await connection.query('SELECT count FROM visitors WHERE id = 1');
    const previousCount = rows.length > 0 ? rows[0].count : 0;
    const newCount = previousCount + 1;
    
    // Update count
    await connection.query('UPDATE visitors SET count = ? WHERE id = 1', [newCount]);
    
    // Log action
    const ipAddress = req.headers['x-forwarded-for'] || req.connection.remoteAddress;
    const userAgent = req.headers['user-agent'];
    await connection.query(
      'INSERT INTO visitor_logs (action, previous_count, new_count, ip_address, user_agent) VALUES (?, ?, ?, ?, ?)',
      ['increment', previousCount, newCount, ipAddress, userAgent]
    );
    
    await connection.commit();
    
    res.json({ 
      count: newCount,
      environment: ENVIRONMENT,
      message: 'Visitor count incremented'
    });
  } catch (error) {
    await connection.rollback();
    console.error('Error incrementing visitor count:', error);
    res.status(500).json({ 
      error: 'Database error',
      message: error.message 
    });
  } finally {
    connection.release();
  }
});

app.post('/api/visitors/reset', async (req, res) => {
  const connection = await pool.getConnection();
  
  try {
    await connection.beginTransaction();
    
    // Get current count
    const [rows] = await connection.query('SELECT count FROM visitors WHERE id = 1');
    const previousCount = rows.length > 0 ? rows[0].count : 0;
    
    // Reset count
    await connection.query('UPDATE visitors SET count = 0 WHERE id = 1');
    
    // Log action
    const ipAddress = req.headers['x-forwarded-for'] || req.connection.remoteAddress;
    const userAgent = req.headers['user-agent'];
    await connection.query(
      'INSERT INTO visitor_logs (action, previous_count, new_count, ip_address, user_agent) VALUES (?, ?, ?, ?, ?)',
      ['reset', previousCount, 0, ipAddress, userAgent]
    );
    
    await connection.commit();
    
    res.json({ 
      count: 0,
      environment: ENVIRONMENT,
      message: 'Visitor count reset'
    });
  } catch (error) {
    await connection.rollback();
    console.error('Error resetting visitor count:', error);
    res.status(500).json({ 
      error: 'Database error',
      message: error.message 
    });
  } finally {
    connection.release();
  }
});

// Get visitor logs (new endpoint)
app.get('/api/visitors/logs', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 50;
    const [rows] = await pool.query(
      'SELECT * FROM visitor_logs ORDER BY created_at DESC LIMIT ?',
      [limit]
    );
    
    res.json({ 
      logs: rows,
      count: rows.length,
      environment: ENVIRONMENT
    });
  } catch (error) {
    console.error('Error fetching logs:', error);
    res.status(500).json({ 
      error: 'Database error',
      message: error.message 
    });
  }
});

// Initialize database connection on startup
async function initializeDatabase() {
  try {
    const connection = await pool.getConnection();
    console.log('✅ Database connected successfully');
    
    // Ensure visitor record exists
    const [rows] = await connection.query('SELECT count FROM visitors WHERE id = 1');
    if (rows.length === 0) {
      await connection.query('INSERT INTO visitors (id, count) VALUES (1, 0)');
      console.log('✅ Initialized visitor record');
    }
    
    connection.release();
  } catch (error) {
    console.error('❌ Database initialization error:', error);
    // Don't exit, allow server to start even if DB is temporarily unavailable
  }
}

// Start server
const server = app.listen(PORT, '0.0.0.0', async () => {
  console.log(`🚀 Backend server running on port ${PORT}`);
  console.log(`🌍 Environment: ${ENVIRONMENT}`);
  await initializeDatabase();
});

// Graceful shutdown
process.on('SIGTERM', async () => {
  console.log('SIGTERM signal received: closing HTTP server');
  server.close(async () => {
    console.log('HTTP server closed');
    await pool.end();
    console.log('Database pool closed');
    process.exit(0);
  });
});

// Export for testing
module.exports = { app, server, pool };
