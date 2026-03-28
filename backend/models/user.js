const mongoose = require("mongoose");

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true },
    email: {
      type: String,
      required: true,
      lowercase: true,
      trim: true,
      unique: true,
      index: true,
    },
    passwordHash: { type: String },

    // ✅ Firebase Google UID — used as Firestore doc key for Google users
    firebaseUid: { type: String, default: null },

    authProvider: {
      type: String,
      enum: ["email", "google", "both"],
      default: "email",
    },

    isVerified: {
      type: Boolean,
      default: false,
    },

    profileImage: { type: String, trim: true, default: "default-profile.png" },

    // ✅ FCM push token — synced to Firestore via updateFcmToken endpoint
    fcmToken: { type: String, default: null },

    // ✅ Plan fields
    plan: {
      type: String,
      enum: ["none", "trial", "elite", "royal", "unlimited"],
      default: "none",
    },

    planStartDate:  { type: Date, default: null },
    planExpiryDate: { type: Date, default: null }, // null = never expires (unlimited)

    isPremium: { type: Boolean, default: false },

    paymentHistory: [
      {
        transactionId: { type: String },
        esewaRefId:    { type: String },
        plan:          { type: String },
        amount:        { type: Number },
        status: {
          type: String,
          enum: ["success", "failed", "pending"],
          default: "pending",
        },
        date: { type: Date, default: Date.now },
      },
    ],
  },
  { timestamps: true }
);

// ─── Virtuals ────────────────────────────────────────────────────────────────

userSchema.virtual("isPlanActive").get(function () {
  if (this.plan === "none") return false;
  if (this.planExpiryDate === null) return true;
  return new Date() < this.planExpiryDate;
});

userSchema.virtual("secondsRemaining").get(function () {
  if (this.plan === "none") return 0;
  if (this.planExpiryDate === null) return null;
  return Math.max(0, Math.floor((this.planExpiryDate - new Date()) / 1000));
});

// ─── Pre-save hook ───────────────────────────────────────────────────────────

userSchema.pre("save", async function () {
  if (this.plan === "none") {
    this.isPremium = false;
  } else if (this.planExpiryDate === null) {
    this.isPremium = true;
  } else {
    this.isPremium = new Date() < this.planExpiryDate;
  }
});

module.exports = mongoose.model("User", userSchema);