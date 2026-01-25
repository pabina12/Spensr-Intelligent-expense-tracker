const nodemailer = require("nodemailer");
require("dotenv").config({ path: "../.env" }); // Points to the .env in the backend folder

const sendOtpEmail = async (email, otp) => {
  const transporter = nodemailer.createTransport({
    service: "gmail",
    auth: {
      user: process.env.EMAIL_USER,
      pass: process.env.EMAIL_PASS,
    },
  });

  const mailOptions = {
    from: process.env.EMAIL_USER,
    to: email,
    subject: "Your Spensr Verification Code",
    text: `Your OTP is: ${otp}. It expires in 10 minutes.`,
  };

  return transporter.sendMail(mailOptions);
};

module.exports = sendOtpEmail;