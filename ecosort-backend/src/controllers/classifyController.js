const { classifyWaste } = require("../utils/mockClassifier");
const { classifyWasteWithAI } = require("../utils/aiClassifier");
const disposalInstructions = require("../utils/instructions");

async function classifyImage(req, res) {
  try {
    if (!req.file) {
      return res.status(400).json({
        error: "No image uploaded. Please upload an image using the 'image' field."
      });
    }

    const aiResult = await classifyWasteWithAI(req.file);
    const category = aiResult.category || classifyWaste(req.file);
    const instructions = disposalInstructions[category] || "No disposal instructions available.";

    return res.status(200).json({
      category,
      instructions,
      source: aiResult.category ? "ai" : "mock"
    });
  } catch (error) {
    return res.status(500).json({
      error: "Failed to classify image.",
      details: error.message
    });
  }
}

module.exports = {
  classifyImage
};
