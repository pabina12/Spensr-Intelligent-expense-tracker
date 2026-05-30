require("dotenv").config();
const express  = require("express");
const cors     = require("cors");
const path     = require("path");
const connectDB = require("./config/db");
const admin    = require("firebase-admin");

// ── Firebase Admin ────────────────────────────────────────────────────────────
const serviceAccountPath = process.env.NODE_ENV === "production"
  ? "/etc/secrets/firebase-service-account.json"
  : "./firebase-service-account.json";

const serviceAccount = require(serviceAccountPath);
if (!admin.apps.length) {
  admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
  console.log("🔥 Firebase Admin SDK Initialized");
} else {
  admin.app();
}

// ── Routes ────────────────────────────────────────────────────────────────────
const authRoutes        = require("./routes/auth.routes.js");
const transactionRoutes = require("./routes/transaction.routes.js");
const paymentRoutes     = require("./routes/payment.routes.js");
const budgetRoutes      = require("./routes/budget.routes.js");
const featureRoutes     = require("./routes/feature.routes.js");

const app = express();

// ── Middleware ────────────────────────────────────────────────────────────────
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(express.static(path.join(__dirname, "public")));

app.use((req, res, next) => {
  console.log(`➡️  ${new Date().toLocaleTimeString()} | ${req.method} ${req.url}`);
  next();
});

// ── API routes ────────────────────────────────────────────────────────────────
// /api/auth/fcm-token  ← reachable here, matches Flutter's ApiConfig.baseUrl + /api/auth/fcm-token
app.use("/api/auth",    authRoutes);
app.use("/api/payment", paymentRoutes);
app.use("/api",         transactionRoutes);
app.use("/api",         budgetRoutes);
app.use("/api",         featureRoutes);

// ── 404 ───────────────────────────────────────────────────────────────────────
app.use((req, res) => {
  res.status(404).json({ message: `Route ${req.method} ${req.url} not found` });
});

// ── Global error handler ──────────────────────────────────────────────────────
app.use((err, req, res, next) => {
  console.error("[GLOBAL ERROR]", err.stack);
  res.status(err.status || 500).json({
    message: err.message || "Internal server error",
  });
});

// ── Start ─────────────────────────────────────────────────────────────────────
const PORT       = process.env.PORT       || 5000;
// const CURRENT_IP = process.env.LOCAL_IP   || "https://spensr-backend.onrender.com";
const CURRENT_IP = process.env.LOCAL_IP   || "http://192.168.1.89:5000";
const startServer = async () => {
  try {
    await connectDB();
    console.log("✅ MongoDB Connected");
    app.listen(PORT, "0.0.0.0", () => {
      console.log(`
🚀 Server is UP!
🏠 Local:           http://localhost:${PORT}
📱 Physical Device:  http://${CURRENT_IP}:${PORT}/api
      `);
    });
  } catch (error) {
    console.error("❌ Startup Failed:", error.message);
    process.exit(1);
  }
};

startServer();