const nodemailer = require("nodemailer");

const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: process.env.EMAIL_USER,
    pass: process.env.EMAIL_PASS
  }
});

async function sendOtpEmail(email, otp, purpose) {
  const subject =
    purpose === "verify" ? "Verify your email" : "Reset your password";

  await transporter.sendMail({
    from: process.env.EMAIL_USER,
    to: email,
    subject,
    text: `Your OTP is: ${otp}. It expires in 10 minutes.`
  });
}

module.exports = { sendOtpEmail };
