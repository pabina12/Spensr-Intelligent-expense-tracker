const jwt = require("jsonwebtoken");
const admin = require("firebase-admin");
const User = require("../models/user.js");

/**
 * Professional Auth Middleware
 * Handles both Spensr JWTs and Firebase Google ID Tokens
 */
exports.protect = async (req, res, next) => {
  let token;

  // 1. Check for Bearer token in headers
  if (req.headers.authorization && req.headers.authorization.startsWith("Bearer")) {
    token = req.headers.authorization.split(" ")[1];
  }

  if (!token) {
    return res.status(401).json({ 
      status: "fail", 
      message: "Access denied. No token provided." 
    });
  }

  try {
    let decoded;
    let isFirebaseToken = false;

    // 2. Identify Token Type (Internal JWT vs Firebase)
    try {
      const payloadBase64 = token.split(".")[1];
      const decodedJson = JSON.parse(Buffer.from(payloadBase64, "base64").toString());
      isFirebaseToken = decodedJson.iss && decodedJson.iss.includes("securetoken.google.com");
    } catch (e) {
      return res.status(401).json({ message: "Invalid token format" });
    }

    let currentUser;

    if (isFirebaseToken) {
      // 3a. Handle Firebase Token
      const decodedFirebase = await admin.auth().verifyIdToken(token);
      const email = decodedFirebase.email.toLowerCase().trim();

      // Find or create user (Professional Upsert)
      currentUser = await User.findOne({ email }).select("-passwordHash");

      if (!currentUser) {
        currentUser = await User.create({
          name: decodedFirebase.name || "User",
          email,
          profileImage: decodedFirebase.picture || null,
          firebaseUid: decodedFirebase.uid,
          authProvider: "google",
          isVerified: true,
          plan: "none",
          isPremium: false,
        });
      } else if (!currentUser.firebaseUid || currentUser.authProvider === "email") {
        // Sync existing email user with Google UID if they just signed in with Google
        currentUser.firebaseUid = decodedFirebase.uid;
        currentUser.authProvider = currentUser.authProvider === "email" ? "both" : currentUser.authProvider;
        await currentUser.save();
      }
    } else {
      // 3b. Handle Internal JWT
      decoded = jwt.verify(token, process.env.JWT_SECRET);
      currentUser = await User.findById(decoded.userId).select("-passwordHash");
    }

    // 4. Final Verification
    if (!currentUser) {
      return res.status(401).json({ message: "The user belonging to this token no longer exists." });
    }

    // Grant access to protected route
    req.user = currentUser;
    next();

  } catch (error) {
    console.error("[AUTH MIDDLEWARE ERROR]:", error.name, error.message);
    
    // Professional error responses based on error type
    if (error.name === "TokenExpiredError") {
      return res.status(401).json({ message: "Your session has expired. Please login again." });
    }
    if (error.name === "JsonWebTokenError") {
      return res.status(401).json({ message: "Invalid token. Please login again." });
    }

    return res.status(401).json({ 
      status: "error", 
      message: "Not authorized", 
      error: error.message 
    });
  }
};