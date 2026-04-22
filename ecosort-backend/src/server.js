require("dotenv").config();

const express = require("express");
const cors = require("cors");
const classifyRoutes = require("./routes/classifyRoutes");

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

app.get("/", (req, res) => {
  res.json({
    message: "EcoSort backend is running.",
    endpoint: "POST /classify"
  });
});

app.use("/classify", classifyRoutes);

// Basic global error handler for multer and unexpected errors.
app.use((err, req, res, next) => {
  if (err && err.code === "LIMIT_FILE_SIZE") {
    return res.status(400).json({
      error: "Image is too large. Maximum allowed size is 8 MB."
    });
  }

  if (err) {
    return res.status(500).json({
      error: "Unexpected server error.",
      details: err.message
    });
  }

  return next();
});

app.listen(PORT, () => {
  console.log(`EcoSort backend listening on port ${PORT}`);
});
