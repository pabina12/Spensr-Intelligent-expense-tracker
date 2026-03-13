require('dotenv').config();
const express = require('express');
const cors = require('cors');
const connectDB = require('./config/db');
const admin = require('firebase-admin');

// ── Firebase Admin ────────────────────────────────────────────────────────────
const serviceAccount = require('./firebase-service-account.json');
if (!admin.apps.length) {
  admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
  console.log('🔥 Firebase Admin SDK Initialized');
} else {
  admin.app();
}

// ── Import Routes ─────────────────────────────────────────────────────────────
const authRoutes = require('./routes/auth.routes.js');
const transactionRoutes = require('./routes/transaction.routes.js');
const paymentRoutes = require('./routes/payment.routes.js');

const app = express();

// ── Middleware ────────────────────────────────────────────────────────────────
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// ── Request Logger (Crucial for debugging mobile connections) ─────────────────
app.use((req, res, next) => {
  console.log(`➡️  ${new Date().toLocaleTimeString()} | ${req.method} ${req.url}`);
  next();
});

// ── Routes ────────────────────────────────────────────────────────────────────
app.use('/api/auth', authRoutes);
app.use('/api/payment', paymentRoutes);
app.use('/api', transactionRoutes);

// ── 404 & Error Handlers ──────────────────────────────────────────────────────
app.use((req, res) => {
  res.status(404).json({ message: `Route ${req.method} ${req.url} not found` });
});

app.use((err, req, res, next) => {
  console.error('[GLOBAL ERROR]', err.stack);
  res.status(err.status || 500).json({
    message: err.message || 'Internal server error',
  });
});

// ── Start Server ──────────────────────────────────────────────────────────────
const PORT = process.env.PORT || 5000;
const CURRENT_IP = '172.25.0.34'; // Updated based on your ipconfig

const startServer = async () => {
  try {
    await connectDB();
    console.log('✅ MongoDB Connected');
    
    // Using '0.0.0.0' allows the server to accept connections from your phone
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`
🚀 Server is UP!
🏠 Local:            http://localhost:${PORT}
📱 Physical Device:   http://${CURRENT_IP}:${PORT}/api
      `);
    });
  } catch (error) {
    console.error('❌ Startup Failed:', error.message);
    process.exit(1);
  }
};

startServer();