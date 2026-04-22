const { categories } = require("./mockClassifier");

const DEFAULT_MODEL = process.env.AI_MODEL || "gpt-4o-mini";
const DEFAULT_API_URL = process.env.AI_API_URL || "https://api.openai.com/v1/chat/completions";

function normalizeCategory(rawCategory) {
  const value = String(rawCategory || "").toLowerCase();

  if (value.includes("plastic")) return "Plastic Waste";
  if (value.includes("paper")) return "Paper Waste";
  if (value.includes("organic") || value.includes("food")) return "Organic Waste";
  if (value.includes("e-waste") || value.includes("electronic") || value.includes("ewaste")) {
    return "E-Waste";
  }
  if (value.includes("hazardous") || value.includes("chemical") || value.includes("medical")) {
    return "Hazardous Waste";
  }

  return null;
}

async function classifyWasteWithAI(file) {
  const apiKey = process.env.AI_API_KEY;
  if (!apiKey) {
    return { category: null, reason: "Missing AI_API_KEY" };
  }

  const mimeType = file.mimetype || "image/jpeg";
  const base64Image = file.buffer.toString("base64");
  const imageDataUri = `data:${mimeType};base64,${base64Image}`;

  const prompt = [
    "You are classifying waste from an image.",
    "Pick exactly one category from this list:",
    categories.join(", "),
    "Respond in strict JSON only like this:",
    '{"category":"Plastic Waste"}',
  ].join(" ");

  const response = await fetch(DEFAULT_API_URL, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model: DEFAULT_MODEL,
      temperature: 0.1,
      messages: [
        {
          role: "user",
          content: [
            { type: "text", text: prompt },
            { type: "image_url", image_url: { url: imageDataUri } },
          ],
        },
      ],
    }),
  });

  if (!response.ok) {
    const errorText = await response.text();
    return { category: null, reason: `AI API error: ${response.status} ${errorText}` };
  }

  const data = await response.json();
  const content = data?.choices?.[0]?.message?.content || "";

  let parsedCategory = null;

  try {
    const parsed = JSON.parse(content);
    parsedCategory = parsed?.category;
  } catch (_) {
    parsedCategory = content;
  }

  const category = normalizeCategory(parsedCategory);
  if (!category) {
    return { category: null, reason: "AI response did not match supported categories" };
  } 

  console.log(category);

  return { category, reason: null };
}

module.exports = {
  classifyWasteWithAI,
};
