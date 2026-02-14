const express = require("express");
const router = express.Router();
const auth = require("../controllers/auth.controller");
const { protect } = require("../middleware/auth.middleware"); // You likely have an auth middleware

router.post("/signup", auth.signup);
router.post("/verify-otp", auth.verifyOtp);
router.post("/login", auth.login);
router.post("/forgot-password", auth.forgotPassword);
router.post("/reset-password", auth.resetPassword);

// ADD THIS LINE:
// This handles the GET request from your Flutter ProfileViewModel
router.get("/profile", protect, auth.getProfile); 

module.exports = router;