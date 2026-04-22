const express = require("express");
const multer = require("multer");
const { classifyImage } = require("../controllers/classifyController");

const router = express.Router();

const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 8 * 1024 * 1024 // 8 MB
  }
});

router.post("/", upload.single("image"), classifyImage);

module.exports = router;
