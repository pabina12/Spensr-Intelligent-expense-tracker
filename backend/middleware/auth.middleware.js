const jwt   = require("jsonwebtoken");
const admin = require("firebase-admin");
const User  = require("../models/user.js");
console.log('🔴 MIDDLEWARE FILE LOADED AT:', new Date().toISOString());
exports.protect = async (req, res, next) => {
  // ADD THIS:
  console.log('[AUTH] Incoming token email will resolve to:', 
    req.headers.authorization ? 'token present' : 'NO TOKEN');
  let token;

  try {
    if (req.headers.authorization && req.headers.authorization.startsWith("Bearer")) {
      token = req.headers.authorization.split(" ")[1];
    }

    if (!token) {
      return res.status(401).json({ message: "Not authorized, no token" });
    }

    let isFirebaseToken = false;
    try {
      const payloadBase64Url = token.split(".")[1];
      const payloadBase64 = payloadBase64Url.replace(/-/g, "+").replace(/_/g, "/");
      const payload = JSON.parse(Buffer.from(payloadBase64, "base64").toString("utf8"));
      isFirebaseToken = payload.iss && payload.iss.includes("securetoken.google.com");
    } catch (decodeErr) {
      isFirebaseToken = false;
    }

    let currentUser;

    if (isFirebaseToken) {
      const decodedFirebase = await admin.auth().verifyIdToken(token);
      const email = String(decodedFirebase.email || "").toLowerCase().trim();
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
      } else {
        let dirty = false;
        if (!currentUser.firebaseUid) { currentUser.firebaseUid = decodedFirebase.uid; dirty = true; }
        if (currentUser.authProvider === "email") { currentUser.authProvider = "both"; dirty = true; }
        if (dirty) await currentUser.save();
      }
    } else {
      const decoded = jwt.verify(token, process.env.JWT_SECRET);
      currentUser = await User.findById(decoded.userId).select("-passwordHash");
    }

    if (!currentUser) {
      return res.status(401).json({ message: "User not found in system." });
    }

    req.user = currentUser;
    next();

  } catch (error) {
    console.error("[AUTH ERROR]", error.name, "-", error.message);
    return res.status(401).json({ message: "Not authorized", error: error.message });
  }
};  
