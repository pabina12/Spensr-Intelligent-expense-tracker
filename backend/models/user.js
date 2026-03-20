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

    // ✅ Links Firebase Google UID to this MongoDB user
    firebaseUid: { type: String, default: null },

    authProvider: {
      type: String,
      enum: ["email", "google", "both"], // "both" = same email used both methods
      default: "email",
    },

    isVerified: {
      type: Boolean,
      default: false,
    },

    profileImage: { type: String, trim: true, default: "default-profile.png" }, 

    fcmToken: { type: String, default: null },

    // ✅ All 4 plans + "none" for users who haven't bought anything
    plan: {
      type: String,
      enum: ["none", "trial", "elite", "royal", "unlimited"],
      default: "none",
    },

    planStartDate: { type: Date, default: null },
    // null = never expires (unlimited plan)
    planExpiryDate: { type: Date, default: null },

    isPremium: { type: Boolean, default: false },

    paymentHistory: [
      {
        transactionId: { type: String },
        esewaRefId:    { type: String },   // eSewa's refId for verification
        plan:          { type: String },   // which plan was purchased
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

// Is the current plan still active?
userSchema.virtual("isPlanActive").get(function () {
  if (this.plan === "none") return false;
  if (this.planExpiryDate === null) return true; // unlimited never expires
  return new Date() < this.planExpiryDate;
});

// Seconds left on the plan (Flutter uses this to drive countdown timer)
userSchema.virtual("secondsRemaining").get(function () {
  if (this.plan === "none") return 0;
  if (this.planExpiryDate === null) return null; // null = unlimited
  return Math.max(0, Math.floor((this.planExpiryDate - new Date()) / 1000));
});

// ─── Pre-save hook ───────────────────────────────────────────────────────────
// ✅ Use async pattern instead of next() callback
userSchema.pre("save", async function () {
  if (this.plan === "none") {
    this.isPremium = false;
  } else if (this.planExpiryDate === null) {
    this.isPremium = true;
  } else {
    this.isPremium = new Date() < this.planExpiryDate;
  }
  // No next() needed with async
});

module.exports = mongoose.model("User", userSchema);