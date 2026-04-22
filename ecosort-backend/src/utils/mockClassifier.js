const categories = [
  "Plastic Waste",
  "Paper Waste",
  "Organic Waste",
  "E-Waste",
  "Hazardous Waste"
];

function pickRandomCategory() {
  const randomIndex = Math.floor(Math.random() * categories.length);
  return categories[randomIndex];
}

function classifyWaste(file) {
  if (!file) {
    throw new Error("Image file is required for classification.");
  }

  const fileName = (file.originalname || "").toLowerCase();
  const fileSize = file.size || 0;

  // Lightweight fake-intelligence rules for demo purposes.
  if (fileName.includes("bottle") || fileName.includes("plastic")) {
    return "Plastic Waste";
  }

  if (fileName.includes("paper") || fileName.includes("cardboard")) {
    return "Paper Waste";
  }

  if (fileName.includes("food") || fileName.includes("organic")) {
    return "Organic Waste";
  }

  if (fileName.includes("battery") || fileName.includes("phone") || fileName.includes("laptop")) {
    return "E-Waste";
  }

  if (fileName.includes("chemical") || fileName.includes("paint") || fileName.includes("medical")) {
    return "Hazardous Waste";
  }

  // Use file size as a deterministic fallback before random selection.
  if (fileSize > 4 * 1024 * 1024) {
    return "E-Waste";
  }

  if (fileSize < 200 * 1024) {
    return "Paper Waste";
  }

  return pickRandomCategory();
}

module.exports = {
  categories,
  classifyWaste
};
