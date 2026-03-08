require('dotenv').config();
const express = require('express');
const cors    = require('cors');
const connectDB = require('./config/db');
const admin     = require('firebase-admin');

// ── Firebase Admin ────────────────────────────────────────────────────────────
const serviceAccount = require('./firebase-service-account.json');
if (!admin.apps.length) {
  admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
  console.log('🔥 Firebase Admin SDK Initialized');
} else {
  admin.app();
  console.log('✅ Firebase already initialized');
}

// ── Import Routes ─────────────────────────────────────────────────────────────
const authRoutes        = require('./routes/auth.routes.js');
const transactionRoutes = require('./routes/transaction.routes.js');
const paymentRoutes = require('./routes/payment.routes.js');
const app = express();
const auth = require("./controllers/auth.controller");
// ── Middleware ────────────────────────────────────────────────────────────────
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
// ── Request Logger ────────────────────────────────────────────────────────────
app.use((req, res, next) => {
  console.log(`➡️  ${req.method} ${req.url}`);
  next();
});

// ── Routes ────────────────────────────────────────────────────────────────────
// server.js — ORDER MATTERS
app.use('/api/auth',    authRoutes);
app.use('/api/payment', paymentRoutes);     
app.use('/api',         transactionRoutes); 
// server.js — add this AFTER all app.use() route lines

// ── Global Error Handler ──────────────────────────────────────────────────────
app.use((err, req, res, next) => {
  console.error('[GLOBAL ERROR]', err.name, '-', err.message);
  res.status(err.status || 500).json({
    message: err.message || 'Internal server error',
  });
});

// ── 404 Handler ───────────────────────────────────────────────────────────────
app.use((req, res) => {
  res.status(404).json({ message: `Route ${req.method} ${req.url} not found` });
});
// ── Start Server ──────────────────────────────────────────────────────────────
const PORT = process.env.PORT || 5000;

const startServer = async () => {
  try {
    await connectDB();
    console.log('✅ MongoDB Connected');
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`🚀 Server running on http://localhost:${PORT}`);
      console.log(`📱 Android Emulator: http://10.0.2.2:${PORT}/api`);
      console.log(`📱 Physical Device: http://172.25.0.36:${PORT}/api`);
    });
  } catch (error) {
    console.error('❌ Startup Failed:', error.message);
    process.exit(1);
  }
};

startServer();