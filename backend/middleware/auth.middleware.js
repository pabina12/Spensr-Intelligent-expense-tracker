const jwt = require("jsonwebtoken");
const User = require("../models/user.js"); // Ensure this path to your User model is correct

exports.protect = async (req, res, next) => {
    try {
        let token;

        // 1. Check if token exists in headers
        if (req.headers.authorization && req.headers.authorization.startsWith("Bearer")) {
            token = req.headers.authorization.split(" ")[1];
        }

        if (!token) {
            return res.status(401).json({ message: "Not authorized, no token" });
        }

        // 2. Verify token
        const decoded = jwt.verify(token, process.env.JWT_SECRET);

        // 3. Get user from the token (excluding password) and attach to request
        req.user = await User.findById(decoded.userId).select("-passwordHash");
        
        next();
    } catch (error) {
        res.status(401).json({ message: "Not authorized, token failed" });
    }
};