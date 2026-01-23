const bcrypt = require("bcrypt");
const jwt = require("jsonwebtoken");
const User = require("../models/user");
const Otp = require("../models/otp");

const {
  signupSchema,
  loginSchema,
  verifyOtpSchema,
  forgotSchema,
  resetPasswordSchema,
} = require("../validators/auth.validator");

// Utility functions
const normalizeEmail = (email) => String(email || "").trim().toLowerCase();
const makeOtp = () => String(Math.floor(100000 + Math.random() * 900000));

// JWT Token signing function
const signToken = (userId) =>
  jwt.sign({ userId }, process.env.JWT_SECRET, { expiresIn: "7d" });

// Error handling helper function
const zodError = (res, e) =>
  res.status(400).json({ errors: e.errors.map((err) => err.message) });

exports.signup = async (req, res) => {
  try {
    const parsed = signupSchema.parse(req.body);
    const name = parsed.name;
    const email = normalizeEmail(parsed.email);
    const password = parsed.password;

    if (await User.findOne({ email })) {
      return res.status(400).json({ message: "Email already used" });
    }

    const passwordHash = await bcrypt.hash(password, 10);

    await User.create({
      name,
      email,
      passwordHash,
      authProvider: "email",
      isVerified: false,
    });

    const otp = makeOtp();
    const otpHash = await bcrypt.hash(otp, 10);

    await Otp.deleteMany({ email, purpose: "verify" });

    const expiresAt = new Date(Date.now() + 24 * 60 * 60 * 1000);

    await Otp.create({
      email,
      otpHash,
      purpose: "verify",
      expiresAt,
    });

    return res.status(201).json({ 
      message: "Signup successful. Verify OTP.",
      otp,
    });
  } catch (e) {
    if (e.errors) return zodError(res, e);
    console.error("SIGNUP ERROR:", e);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.login = async (req, res) => {
  try {
    const parsed = loginSchema.parse(req.body);
    const email = normalizeEmail(parsed.email);
    const password = parsed.password;

    const user = await User.findOne({ email });
    if (!user || !user.passwordHash)
      return res.status(400).json({ message: "Invalid credentials" });

    const ok = await bcrypt.compare(password, user.passwordHash);
    if (!ok)
      return res.status(400).json({ message: "Invalid credentials" });

    if (!user.isVerified)
      return res.status(403).json({ message: "Account not verified" });

    // Generate and return token
    const token = signToken(user._id.toString());

    return res.json({
      data: {
        accessToken: token,
        user: {
          id: user._id,
          name: user.name,
          email: user.email,
        },
      },
    });
  } catch (e) {
    if (e.errors) return zodError(res, e);
    console.error("LOGIN ERROR:", e);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.verifyOtp = async (req, res) => {
  try {
    const parsed = verifyOtpSchema.parse(req.body);
    const email = normalizeEmail(parsed.email);
    const otp = String(parsed.otp).trim();

    const otpDoc = await Otp.findOne({
      email,
      purpose: "verify",
    }).sort({ _id: -1 });

    if (!otpDoc)
      return res.status(400).json({ message: "OTP expired or not found" });

    const currentTime = Date.now();
    const expiresTime = otpDoc.expiresAt.getTime();

    if (expiresTime < currentTime) {
      await Otp.deleteMany({ email, purpose: "verify" });
      return res.status(400).json({ message: "OTP expired" });
    }

    const isMatch = await bcrypt.compare(otp, otpDoc.otpHash);
    if (!isMatch)
      return res.status(400).json({ message: "Invalid OTP" });

    await User.updateOne(
      { email },
      { $set: { isVerified: true } }
    );

    await Otp.deleteMany({ email, purpose: "verify" });

    return res.json({ message: "Account verified" });
  } catch (e) {
    if (e.errors) return zodError(res, e);
    console.error("VERIFY OTP ERROR:", e);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.forgotPassword = async (req, res) => {
  try {
    const parsed = forgotSchema.parse(req.body);
    const email = normalizeEmail(parsed.email);

    const user = await User.findOne({ email });
    if (!user)
      return res.status(404).json({ message: "User not found" });

    const otp = makeOtp();
    const otpHash = await bcrypt.hash(otp, 10);

    await Otp.deleteMany({ email, purpose: "reset" });

    const expiresAt = new Date(Date.now() + 24 * 60 * 60 * 1000);

    await Otp.create({
      email,
      otpHash,
      purpose: "reset",
      expiresAt,
    });

    return res.json({
      message: "Reset OTP generated",
      otp,
    });
  } catch (e) {
    if (e.errors) return zodError(res, e);
    console.error("FORGOT ERROR:", e);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.resetPassword = async (req, res) => {
  try {
    const parsed = resetPasswordSchema.parse(req.body);
    const email = normalizeEmail(parsed.email);
    const otp = String(parsed.otp).trim();
    const newPassword = parsed.newPassword;

    const otpDoc = await Otp.findOne({
      email,
      purpose: "reset",
    }).sort({ _id: -1 });

    if (!otpDoc)
      return res.status(400).json({ message: "OTP expired or not found" });

    const currentTime = Date.now();
    const expiresTime = otpDoc.expiresAt.getTime();

    if (expiresTime < currentTime) {
      await Otp.deleteMany({ email, purpose: "reset" });
      return res.status(400).json({ message: "OTP expired" });
    }

    const ok = await bcrypt.compare(otp, otpDoc.otpHash);
    if (!ok)
      return res.status(400).json({ message: "Invalid OTP" });

    const passwordHash = await bcrypt.hash(newPassword, 10);
    await User.updateOne(
      { email },
      { $set: { passwordHash } }
    );

    await Otp.deleteMany({ email, purpose: "reset" });

    return res.json({ message: "Password updated" });
  } catch (e) {
    if (e.errors) return zodError(res, e);
    console.error("RESET ERROR:", e);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.checkOtpStatus = async (req, res) => {
  try {
    const { email } = req.query;
    if (!email) {
      return res.status(400).json({ message: "Email required" });
    }

    const normalizedEmail = normalizeEmail(email);

    const otps = await Otp.find({ email: normalizedEmail }).sort({ _id: -1 });

    const now = Date.now();

    return res.json({
      email: normalizedEmail,
      currentTime: new Date(now).toISOString(),
      totalOtps: otps.length,
      otps: otps.map(otp => ({
        purpose: otp.purpose,
        createdAt: otp.createdAt,
        expiresAt: otp.expiresAt,
        timeLeftMs: otp.expiresAt.getTime() - now,
        isExpired: otp.expiresAt.getTime() < now,
      }))
    });
  } catch (e) {
    console.error("CHECK OTP STATUS ERROR:", e);
    return res.status(500).json({ message: "Server error" });
  }
};
