const express = require("express");
const router  = express.Router();
const auth    = require("../controllers/auth.controller");
const { protect } = require("../middleware/auth.middleware");

// ── Public routes (no token needed) ──────────────────────────────────────────
router.post("/signup",          auth.signup);
router.post("/verify-otp",      auth.verifyOtp);
router.post("/login",           auth.login);
router.post("/forgot-password", auth.forgotPassword);
router.post("/reset-password",  auth.resetPassword);


// ── Google Sign In ────────────────────────────────────────────────────────────
// Flutter sends Firebase ID token here after Google Sign In succeeds.
// Works for new users (creates MongoDB record) and existing users (links accounts).
router.post("/google", auth.googleSignIn);

// ── Protected routes (requires Bearer token) ──────────────────────────────────
router.get("/profile",   protect, auth.getProfile);
router.post('/fcm-token', protect, auth.updateFcmToken);
// router.post("/fcm-token", protect, auth.updateFcmToken); 
module.exports = router;