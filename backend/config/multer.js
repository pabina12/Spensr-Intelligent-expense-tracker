const multer = require("multer");
const cloudinary = require("cloudinary").v2;
const { CloudinaryStorage } = require("multer-storage-cloudinary");

cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key:    process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

const storage = new CloudinaryStorage({
  cloudinary,
  params: {
    folder:          "spensr/profile_pictures",
    allowed_formats: ["jpg", "jpeg", "png", "webp"],
    transformation:  [{ width: 300, height: 300, crop: "fill", gravity: "face" }],
  },
});

const uploadProfilePicture = multer({
  storage,
  limits: { fileSize: 2 * 1024 * 1024 },
});

module.exports = { uploadProfilePicture };