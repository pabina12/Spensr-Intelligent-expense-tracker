require('dotenv').config();
const express = require("express");
const mongoose = require("mongoose");
const cors = require('cors');

// Routes
const authRouter = require("./routes/auth");
// const transactionRoutes = require('./routes/transaction.routes.js'); // Add these back as needed

const app = express();
const PORT = process.env.PORT || 5000; // Using 5000 to match your Flutter logs
const SERVER_IP = "172.25.0.34"; // Your actual PC IP from ipconfig

// ── Middleware ────────────────────────────────────────────────────────────────
app.use(cors());
app.use(express.json());

// Request Logger - Crucial for seeing if your phone actually "hits" the server
app.use((req, res, next) => {
  console.log(`➡️  ${new Date().toLocaleTimeString()} | ${req.method} ${req.url}`);
  next();
});
app.get('/api/health', (req, res) => {
  res.status(200).send("Server is Reachable!");
});
// ── Routes ────────────────────────────────────────────────────────────────────
app.use('/api/auth', authRouter); 
// app.use('/api', transactionRoutes); 

// ── Database Connection ───────────────────────────────────────────────────────
const DB = "mongodb+srv://Pabina:pabina020@spensr-fyp.ngbvqas.mongodb.net/spensr-fyp?retryWrites=true&w=majority";

mongoose
  .connect(DB)
  .then(() => {
    console.log("✅ MongoDB Connection Successful");
  })
  .catch((e) => {
    console.error("❌ MongoDB Connection Error:", e);
  });

// ── Start Server ──────────────────────────────────────────────────────────────
app.listen(PORT, "0.0.0.0", () => {
  console.log(`
🚀 Spensr Backend Running!
🏠 Local:            http://localhost:${PORT}
📱 Physical Device:   http://${SERVER_IP}:${PORT}/api/auth/google
  `);
});